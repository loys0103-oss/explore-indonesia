<?php

namespace Tests\Feature;

use App\Models\Admin;
use App\Models\Pengguna;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

/**
 * Tahap 7: mengunci admin.
 *
 * Jalankan:  php artisan test --filter=KunciAdminTest
 *
 * Tes ini memakai database SEMENTARA di memori (SQLite, lihat phpunit.xml),
 * jadi database Supabase TIDAK disentuh sama sekali.
 */
class KunciAdminTest extends TestCase
{
    use RefreshDatabase;

    private const SANDI = 'sandi-tes-123';

    /** Pengaman: tes ini tidak boleh berjalan di database sungguhan. */
    protected function beforeRefreshingDatabase()
    {
        if (config('database.default') !== 'sqlite' || config('database.connections.sqlite.database') !== ':memory:') {
            $this->fail('Tes harus memakai SQLite :memory: (lihat phpunit.xml), bukan database sungguhan.');
        }
    }

    protected function setUp(): void
    {
        parent::setUp();

        DB::table('destinasi')->insert([
            ['id' => 1, 'nama' => 'Bromo', 'provinsi' => 'Jawa Timur', 'status' => 'Aktif'],
            ['id' => 2, 'nama' => 'Rahasia', 'provinsi' => 'Bali', 'status' => 'Draf'],
        ]);
        DB::table('pembayaran')->insert([
            ['nama' => 'BCA VA', 'aktif' => true],
            ['nama' => 'Mati VA', 'aktif' => false],
        ]);
        DB::table('notifikasi')->insert([
            ['judul' => 'Promo', 'pesan' => 'Untuk semua', 'tujuan' => 'Semua pengguna'],
            ['judul' => 'Pribadi', 'pesan' => 'Pesanan #EXP-1 milik Sarah', 'tujuan' => 'Pengguna tertentu'],
        ]);
        DB::table('tips')->insert([
            ['judul' => 'Terbit', 'status' => 'Terbit'],
            ['judul' => 'Masih draf', 'status' => 'Draf'],
        ]);
        DB::table('pengguna')->insert([
            ['id' => 1, 'nama' => 'Sarah', 'email' => 'sarah@contoh.id', 'password' => Hash::make(self::SANDI)],
        ]);
        DB::table('ulasan')->insert([
            ['nama' => 'Sarah', 'destinasi' => 'Bromo', 'rating' => 5, 'komentar' => 'Bagus', 'status' => 'Tampil', 'pengguna_id' => 1],
            ['nama' => 'Budi', 'destinasi' => 'Bromo', 'rating' => 1, 'komentar' => 'Belum ditinjau', 'status' => 'Disembunyikan', 'pengguna_id' => null],
        ]);
        DB::table('pemesanan')->insert([
            ['id' => 1, 'kode' => '#EXP-1', 'nama' => 'Sarah', 'email' => 'sarah@contoh.id', 'destinasi' => 'Bromo',
                'tglKunjung' => '20 Juli 2026', 'status' => 'Menunggu Konfirmasi'],
        ]);
    }

    private function buatAdmin(): Admin
    {
        return Admin::create(['nama' => 'Admin Utama', 'email' => 'admin@contoh.id', 'password' => self::SANDI]);
    }

    private function tokenAdmin(): string
    {
        $this->buatAdmin();

        return $this->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => self::SANDI])
            ->assertOk()->json('token');
    }

    private function tokenWisatawan(): string
    {
        return $this->postJson('/api/akun/masuk', ['identitas' => 'sarah@contoh.id', 'password' => self::SANDI])
            ->assertOk()->json('token');
    }

    /** Semua API admin yang harus terkunci: [cara, alamat, isi]. */
    private function apiAdmin(): array
    {
        return [
            ['GET', '/api/admin/semua', []],
            ['GET', '/api/admin/profil', []],
            ['GET', '/api/pengguna', []],
            ['GET', '/api/pengguna/1', []],
            ['GET', '/api/pemesanan', []],
            ['GET', '/api/pemesanan/1', []],
            ['GET', '/api/promo', []],
            ['GET', '/api/destinasi/2', []],
            ['POST', '/api/destinasi', ['nama' => 'Baru', 'provinsi' => 'Bali', 'harga' => 1]],
            ['PUT', '/api/destinasi/1', ['status' => 'Nonaktif']],
            ['DELETE', '/api/destinasi/1', []],
            ['POST', '/api/aktivitas', []],
            ['POST', '/api/kuliner', []],
            ['POST', '/api/tips', []],
            ['PUT', '/api/pembayaran/1', ['aktif' => false]],          // saklar
            ['PUT', '/api/ulasan/2', ['status' => 'Tampil']],           // Tampilkan ulasan
            ['DELETE', '/api/ulasan/1', []],
            ['PUT', '/api/pemesanan/1', ['status' => 'Dikonfirmasi']],  // konfirmasi pesanan
            ['PUT', '/api/pengguna/1', ['status' => 'Diblokir']],
            ['DELETE', '/api/pengguna/1', []],
            ['POST', '/api/promo', []],
            ['POST', '/api/notifikasi', ['judul' => 'X', 'pesan' => 'Y']],  // kirim notifikasi
            ['POST', '/api/admin/keluar', []],
        ];
    }

    // ------------------------------------------------------------ artisan

    public function test_admin_buat_membuat_akun_dengan_sandi_ter_hash(): void
    {
        $this->artisan('admin:buat')
            ->expectsQuestion('Email admin', 'Admin@Contoh.ID')
            ->expectsQuestion('Nama admin', 'Admin Utama')
            ->expectsQuestion('Kata sandi (minimal 8 karakter, tidak terlihat saat diketik)', self::SANDI)
            ->expectsQuestion('Ulangi kata sandi', self::SANDI)
            ->assertSuccessful();

        $admin = Admin::where('email', 'admin@contoh.id')->firstOrFail();
        $this->assertNotSame(self::SANDI, $admin->password);
        $this->assertTrue(Hash::check(self::SANDI, $admin->password));
    }

    public function test_admin_buat_menolak_sandi_pendek_dan_sandi_tidak_sama(): void
    {
        $this->artisan('admin:buat')
            ->expectsQuestion('Email admin', 'admin@contoh.id')
            ->expectsQuestion('Nama admin', 'Admin Utama')
            ->expectsQuestion('Kata sandi (minimal 8 karakter, tidak terlihat saat diketik)', 'pendek')
            ->assertFailed();

        $this->artisan('admin:buat')
            ->expectsQuestion('Email admin', 'admin@contoh.id')
            ->expectsQuestion('Nama admin', 'Admin Utama')
            ->expectsQuestion('Kata sandi (minimal 8 karakter, tidak terlihat saat diketik)', self::SANDI)
            ->expectsQuestion('Ulangi kata sandi', 'beda-sandi-123')
            ->assertFailed();

        $this->assertSame(0, Admin::count());
    }

    public function test_admin_buat_bisa_mengganti_sandi_dan_menghapus_sesi_lama(): void
    {
        $token = $this->tokenAdmin();

        $this->artisan('admin:buat')
            ->expectsQuestion('Email admin', 'admin@contoh.id')
            ->expectsConfirmation('Admin admin@contoh.id sudah ada. Ganti kata sandinya?', 'yes')
            ->expectsQuestion('Kata sandi (minimal 8 karakter, tidak terlihat saat diketik)', 'sandi-baru-456')
            ->expectsQuestion('Ulangi kata sandi', 'sandi-baru-456')
            ->assertSuccessful();

        $this->assertSame(1, Admin::count());
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/admin/profil')->assertUnauthorized();
        $this->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => 'sandi-baru-456'])->assertOk();
    }

    // ------------------------------------------------------------ login admin

    public function test_login_admin_salah_ditolak_dan_benar_mendapat_token(): void
    {
        $this->buatAdmin();

        $this->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => 'salah-sandi'])
            ->assertStatus(422)->assertJsonPath('errors.email.0', 'Email atau kata sandi salah.');

        // Sandi wisatawan tidak bisa dipakai untuk login admin.
        $this->postJson('/api/admin/masuk', ['email' => 'sarah@contoh.id', 'password' => self::SANDI])
            ->assertStatus(422);

        $jawab = $this->postJson('/api/admin/masuk', ['email' => 'ADMIN@contoh.id', 'password' => self::SANDI])
            ->assertOk()->assertJsonPath('admin.nama', 'Admin Utama');
        $this->assertArrayNotHasKey('password', $jawab->json('admin'));
        $this->assertNotEmpty($jawab->json('token'));
    }

    public function test_login_admin_dibatasi_5_kali_per_menit(): void
    {
        $this->buatAdmin();
        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => 'salah-sandi'])->assertStatus(422);
        }
        $this->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => self::SANDI])->assertStatus(429);
    }

    // ------------------------------------------------------------ penguncian

    public function test_semua_api_admin_menolak_tanpa_token(): void
    {
        foreach ($this->apiAdmin() as [$cara, $alamat, $isi]) {
            $this->json($cara, $alamat, $isi)->assertStatus(401, "$cara $alamat harus 401 tanpa token");
        }
        // Tidak ada yang berubah.
        $this->assertSame('Aktif', DB::table('destinasi')->where('id', 1)->value('status'));
        $this->assertSame('Menunggu Konfirmasi', DB::table('pemesanan')->where('id', 1)->value('status'));
        $this->assertSame(2, DB::table('notifikasi')->count());
    }

    /**
     * Dibuka langsung di tab browser (Accept: text/html), tanpa Accept sama
     * sekali, atau dengan token palsu: tetap JSON 401 singkat, bukan error 500
     * "Route [login] not defined" dengan daftar file.
     */
    public function test_api_terkunci_dibuka_dari_browser_tetap_json_401_singkat(): void
    {
        $kepala = [
            'Chrome' => ['Accept' => 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8'],
            'tanpa Accept' => ['Accept' => ''],
            'token palsu' => ['Accept' => 'text/html', 'Authorization' => 'Bearer 1|palsu'],
        ];
        $alamat = array_merge($this->apiAdmin(), [
            ['GET', '/api/akun/profil', []],
            ['GET', '/api/akun/pemesanan', []],
            ['GET', '/api/akun/favorit', []],
        ]);

        foreach ($kepala as $nama => $h) {
            foreach ($alamat as [$cara, $jalur]) {
                $this->app['auth']->forgetGuards();
                $jawab = $this->call($cara, $jalur, [], [], [], $this->transformHeadersToServerVars($h));
                $jawab->assertStatus(401, "$nama: $cara $jalur");
                $this->assertStringContainsString('application/json', $jawab->headers->get('Content-Type'));
                $this->assertSame('{"message":"Unauthenticated."}', $jawab->getContent(), "$nama: $cara $jalur");
            }
        }
    }

    public function test_token_wisatawan_ditolak_di_api_admin(): void
    {
        $token = $this->tokenWisatawan();

        foreach ($this->apiAdmin() as [$cara, $alamat, $isi]) {
            $this->app['auth']->forgetGuards();
            $this->withToken($token)->json($cara, $alamat, $isi)
                ->assertStatus(403, "$cara $alamat harus 403 untuk wisatawan");
        }
        $this->assertSame('Aktif', DB::table('pengguna')->where('id', 1)->value('status'));
        $this->assertSame('Menunggu Konfirmasi', DB::table('pemesanan')->where('id', 1)->value('status'));

        // Nomor data yang TIDAK ada pun tetap 403 (bukan 404), supaya wisatawan
        // tidak bisa menebak nomor pesanan/pengguna mana yang ada.
        foreach (['/api/pemesanan/999', '/api/pengguna/999', '/api/destinasi/999'] as $alamat) {
            $this->app['auth']->forgetGuards();
            $this->withToken($token)->getJson($alamat)->assertStatus(403, $alamat);
        }
    }

    public function test_token_admin_ditolak_di_api_akun_wisatawan(): void
    {
        $token = $this->tokenAdmin();

        foreach (['/api/akun/profil', '/api/akun/favorit', '/api/akun/pemesanan'] as $alamat) {
            $this->withToken($token)->getJson($alamat)->assertStatus(403);
        }
    }

    public function test_admin_yang_login_bisa_mengelola_data(): void
    {
        $token = $this->tokenAdmin();
        $admin = fn () => $this->withToken($token);

        $semua = $admin()->getJson('/api/admin/semua')->assertOk();
        $this->assertCount(2, $semua->json('destinasi'));      // termasuk Draf
        $this->assertCount(2, $semua->json('notifikasi'));     // termasuk "Pengguna tertentu"
        $this->assertArrayNotHasKey('password', $semua->json('pengguna.0'));

        $admin()->getJson('/api/pengguna')->assertOk()->assertJsonCount(1);
        $admin()->putJson('/api/pemesanan/1', ['status' => 'Dikonfirmasi'])->assertOk();
        $admin()->putJson('/api/pembayaran/2', ['aktif' => true])->assertOk();
        $admin()->putJson('/api/ulasan/2', ['status' => 'Tampil'])->assertOk();
        $admin()->postJson('/api/notifikasi', ['judul' => 'Baru', 'pesan' => 'Halo semua'])->assertCreated();
        $admin()->postJson('/api/destinasi', ['nama' => 'Baru', 'provinsi' => 'Bali', 'harga' => 1000])->assertCreated();

        $this->assertSame('Dikonfirmasi', DB::table('pemesanan')->where('id', 1)->value('status'));
    }

    public function test_keluar_dan_token_kedaluwarsa_tidak_berlaku_lagi(): void
    {
        $token = $this->tokenAdmin();
        $this->withToken($token)->postJson('/api/admin/keluar')->assertOk();
        $this->app['auth']->forgetGuards();
        $this->withToken($token)->getJson('/api/admin/profil')->assertUnauthorized();

        // Token dibuat dengan batas 12 jam.
        $token2 = $this->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => self::SANDI])->json('token');
        $this->app['auth']->forgetGuards();
        $this->withToken($token2)->getJson('/api/admin/profil')->assertOk();
        $this->travel(13)->hours();
        $this->app['auth']->forgetGuards();
        $this->withToken($token2)->getJson('/api/admin/profil')->assertUnauthorized();
    }

    // ------------------------------------------------------------ tetap terbuka

    public function test_api_flutter_tetap_terbuka_tapi_hanya_data_yang_boleh_dilihat(): void
    {
        $this->getJson('/api/destinasi')->assertOk()->assertJsonCount(1)->assertJsonPath('0.nama', 'Bromo');
        $this->getJson('/api/destinasi/1/pelengkap')->assertOk()->assertJsonCount(1, 'ulasan');
        $this->getJson('/api/destinasi/2/pelengkap')->assertNotFound();     // Draf
        $this->getJson('/api/pembayaran')->assertOk()->assertJsonCount(1)->assertJsonPath('0.nama', 'BCA VA');
        $this->getJson('/api/notifikasi')->assertOk()->assertJsonCount(1)->assertJsonPath('0.judul', 'Promo');
        $this->getJson('/api/tips')->assertOk()->assertJsonCount(1)->assertJsonPath('0.judul', 'Terbit');
        $this->getJson('/api/aktivitas')->assertOk();
        $this->getJson('/api/kuliner')->assertOk();

        $ulasan = $this->getJson('/api/ulasan')->assertOk()->assertJsonCount(1);
        $this->assertArrayNotHasKey('pengguna_id', $ulasan->json('0'));
        $pelengkap = $this->getJson('/api/destinasi/1/pelengkap')->json('ulasan.0');
        $this->assertArrayNotHasKey('pengguna_id', $pelengkap);
    }

    public function test_api_akun_wisatawan_tetap_memakai_token_wisatawan(): void
    {
        $this->getJson('/api/akun/profil')->assertUnauthorized();
        $token = $this->tokenWisatawan();
        $this->withToken($token)->getJson('/api/akun/profil')->assertOk()->assertJsonPath('email', 'sarah@contoh.id');
    }
}
