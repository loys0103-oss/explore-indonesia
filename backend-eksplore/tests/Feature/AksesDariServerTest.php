<?php

namespace Tests\Feature;

use App\Http\Middleware\HanyaDariServer;
use App\Models\Admin;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

/**
 * Halaman admin & API admin hanya dari laptop server; API wisatawan tetap
 * bisa dipakai dari HP di Wi-Fi yang sama.
 *
 * Jalankan:  php artisan test --filter=AksesDariServerTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 */
class AksesDariServerTest extends TestCase
{
    use RefreshDatabase;

    private const HP = '192.168.1.23';

    private const SANDI = 'sandi-tes-123';

    protected function beforeRefreshingDatabase()
    {
        if (config('database.default') !== 'sqlite' || config('database.connections.sqlite.database') !== ':memory:') {
            $this->fail('Tes harus memakai SQLite :memory: (lihat phpunit.xml), bukan database sungguhan.');
        }
    }

    protected function setUp(): void
    {
        parent::setUp();
        DB::table('destinasi')->insert(['id' => 1, 'nama' => 'Bromo', 'provinsi' => 'Jawa Timur', 'status' => 'Aktif']);
        DB::table('pengguna')->insert(['id' => 1, 'nama' => 'Sarah', 'email' => 'sarah@contoh.id', 'password' => Hash::make(self::SANDI)]);
        Admin::create(['nama' => 'Admin Utama', 'email' => 'admin@contoh.id', 'password' => self::SANDI]);
    }

    /** Pura-pura permintaan datang dari alamat [ip]. */
    private function dari(string $ip): static
    {
        $this->app['auth']->forgetGuards();

        return $this->withServerVariables(['REMOTE_ADDR' => $ip]);
    }

    public function test_file_admin_tidak_ada_lagi_di_folder_public(): void
    {
        // File di public dikirim langsung tanpa Laravel -> tidak bisa dijaga.
        $this->assertFileDoesNotExist(public_path('admin/index.html'));
        $this->assertDirectoryDoesNotExist(public_path('admin'));
        $this->assertFileExists(resource_path('admin/index.html'));
    }

    public function test_halaman_admin_terbuka_dari_laptop_server(): void
    {
        foreach (['127.0.0.1', '::1'] as $ip) {
            foreach (['/admin/index.html', '/admin', '/admin/'] as $alamat) {
                $jawab = $this->dari($ip)->get($alamat);
                $jawab->assertOk();
                $this->assertStringContainsString('Masuk Admin', $jawab->getContent(), "$ip $alamat");
                $this->assertStringContainsString('text/html', $jawab->headers->get('Content-Type'));
            }
        }
    }

    public function test_halaman_admin_ditolak_dari_hp(): void
    {
        foreach (['/admin/index.html', '/admin'] as $alamat) {
            $jawab = $this->dari(self::HP)->get($alamat);
            $jawab->assertForbidden();
            $this->assertStringContainsString(HanyaDariServer::PESAN, $jawab->getContent());
            $this->assertStringNotContainsString('Masuk Admin', $jawab->getContent());
            $this->assertStringNotContainsString('DATA_AWAL', $jawab->getContent());
        }
    }

    public function test_header_palsu_tidak_bisa_menyamar_jadi_laptop(): void
    {
        $this->dari(self::HP)
            ->withHeaders(['X-Forwarded-For' => '127.0.0.1', 'X-Real-IP' => '127.0.0.1', 'Host' => 'localhost'])
            ->get('/admin/index.html')
            ->assertForbidden();
    }

    public function test_api_admin_dan_login_admin_ditolak_dari_hp(): void
    {
        // Login admin dari HP ditolak, walaupun sandinya benar.
        $this->dari(self::HP)->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => self::SANDI])
            ->assertForbidden()->assertExactJson(['message' => HanyaDariServer::PESAN]);

        // Token admin yang sah (dibuat di laptop) pun tidak bisa dipakai dari HP.
        $token = $this->dari('127.0.0.1')->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => self::SANDI])
            ->assertOk()->json('token');

        foreach ([
            ['GET', '/api/admin/semua'], ['GET', '/api/admin/profil'], ['GET', '/api/pengguna'],
            ['GET', '/api/pemesanan'], ['PUT', '/api/pemesanan/1'], ['POST', '/api/notifikasi'],
            ['DELETE', '/api/destinasi/1'], ['POST', '/api/admin/keluar'],
        ] as [$cara, $alamat]) {
            $this->dari(self::HP)->withToken($token)->json($cara, $alamat, ['status' => 'Dikonfirmasi'])
                ->assertStatus(403, "$cara $alamat harus 403 dari HP");
            // Tanpa token pun jawabannya 403 (bukan 401), jadi HP tidak tahu apa-apa.
            $this->dari(self::HP)->withoutToken()->json($cara, $alamat)->assertStatus(403);
        }

        // Dari laptop, token yang sama tetap jalan; tanpa token tetap 401.
        $this->dari('127.0.0.1')->withToken($token)->getJson('/api/admin/semua')->assertOk();
        $this->dari('127.0.0.1')->withoutToken()->getJson('/api/pengguna')->assertUnauthorized();
    }

    public function test_api_wisatawan_tetap_bisa_dipakai_dari_hp(): void
    {
        $this->dari(self::HP)->getJson('/api/destinasi')->assertOk()->assertJsonCount(1);
        $this->dari(self::HP)->getJson('/api/destinasi/1/pelengkap')->assertOk();
        $this->dari(self::HP)->getJson('/api/pembayaran')->assertOk();
        $this->dari(self::HP)->getJson('/api/notifikasi')->assertOk();

        $token = $this->dari(self::HP)->postJson('/api/akun/masuk', ['identitas' => 'sarah@contoh.id', 'password' => self::SANDI])
            ->assertOk()->json('token');
        $this->dari(self::HP)->withToken($token)->getJson('/api/akun/profil')->assertOk()->assertJsonPath('nama', 'Sarah');
        $this->dari(self::HP)->withToken($token)->getJson('/api/akun/pemesanan')->assertOk();
    }

    public function test_cors_mengizinkan_flutter_dari_laptop_dan_wifi_tapi_bukan_situs_lain(): void
    {
        $izin = fn (string $asal) => $this->dari(self::HP)->call('OPTIONS', '/api/akun/profil', [], [], [], [
            'HTTP_ORIGIN' => $asal,
            'HTTP_ACCESS_CONTROL_REQUEST_METHOD' => 'GET',
            'HTTP_ACCESS_CONTROL_REQUEST_HEADERS' => 'authorization',
        ])->headers->get('Access-Control-Allow-Origin');

        foreach (['http://localhost:8080', 'http://127.0.0.1:8080', 'http://192.168.1.5:8080',
            'http://10.0.0.7:8080', 'http://172.20.10.2:8080', 'http://localhost:53122'] as $asal) {
            $this->assertSame($asal, $izin($asal), "$asal harus diizinkan");
        }
        foreach (['https://situs-jahat.com', 'http://192.168.1.5.situs-jahat.com', 'http://172.32.0.1:8080'] as $asal) {
            $this->assertNull($izin($asal), "$asal tidak boleh diizinkan");
        }
    }
}
