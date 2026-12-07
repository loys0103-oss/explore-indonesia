<?php

namespace Tests\Feature;

use App\Models\Destinasi;
use App\Models\Pengguna;
use App\Models\Rencana;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Rencana Liburan Bersama — Langkah 3: API usulan destinasi & voting.
 *
 * Jalankan:  php artisan test --filter=RencanaUsulanApiTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 */
class RencanaUsulanApiTest extends TestCase
{
    use RefreshDatabase;

    private Pengguna $sarah;

    private Pengguna $budi;

    private Pengguna $ivana;

    private Rencana $rencana;

    protected function beforeRefreshingDatabase()
    {
        if (config('database.default') !== 'sqlite' || config('database.connections.sqlite.database') !== ':memory:') {
            $this->fail('Tes harus memakai SQLite :memory: (lihat phpunit.xml), bukan database sungguhan.');
        }
    }

    protected function setUp(): void
    {
        parent::setUp();

        $this->sarah = $this->pengguna('Sarah');
        $this->budi = $this->pengguna('Budi');
        $this->ivana = $this->pengguna('Ivana');   // BUKAN anggota grup

        // Grup berisi Sarah (pembuat) dan Budi.
        $this->rencana = Rencana::create(['nama' => 'Liburan Bersama', 'pembuat_id' => $this->sarah->id]);
        $this->rencana->anggota()->create(['pengguna_id' => $this->sarah->id, 'peran' => 'Pembuat']);
        $this->rencana->anggota()->create(['pengguna_id' => $this->budi->id]);
    }

    private function pengguna(string $nama): Pengguna
    {
        return Pengguna::create([
            'nama' => $nama, 'email' => strtolower($nama).'@contoh.id', 'hp' => '0812',
            'bergabung' => '2026-12-01', 'status' => 'Aktif',
        ]);
    }

    private function destinasi(string $nama, string $status = 'Aktif'): Destinasi
    {
        return Destinasi::forceCreate(['nama' => $nama, 'provinsi' => 'Bali', 'status' => $status, 'harga' => 50000]);
    }

    private function url(string $akhir = ''): string
    {
        return "/api/akun/rencana/{$this->rencana->id}/usulan".$akhir;
    }

    public function test_anggota_mengusulkan_destinasi(): void
    {
        $kuta = $this->destinasi('Pantai Kuta');
        Sanctum::actingAs($this->budi);

        $this->postJson($this->url(), ['destinasi_id' => $kuta->id, 'catatan' => ' Pantainya bagus '])
            ->assertCreated()
            ->assertJsonPath('destinasi.nama', 'Pantai Kuta')
            ->assertJsonPath('pengusul.nama', 'Budi')
            ->assertJsonPath('catatan', 'Pantainya bagus')
            ->assertJsonPath('jumlah_suara', 0)
            ->assertJsonPath('saya_memilih', false);
    }

    public function test_destinasi_yang_sama_atau_tidak_aktif_ditolak(): void
    {
        $kuta = $this->destinasi('Pantai Kuta');
        $draf = $this->destinasi('Pantai Rahasia', 'Draf');
        Sanctum::actingAs($this->budi);

        $this->postJson($this->url(), ['destinasi_id' => $kuta->id])->assertCreated();
        $this->postJson($this->url(), ['destinasi_id' => $kuta->id])->assertStatus(422)
            ->assertJsonPath('errors.destinasi_id.0', 'Pantai Kuta sudah diusulkan di rencana ini. Beri suara saja.');
        $this->postJson($this->url(), ['destinasi_id' => $draf->id])->assertStatus(422)
            ->assertJsonPath('errors.destinasi_id.0', 'Destinasi ini sudah tidak tersedia.');
    }

    public function test_voting_satu_suara_per_orang_dan_urutan_suara_terbanyak(): void
    {
        $kuta = $this->destinasi('Pantai Kuta');
        $ubud = $this->destinasi('Ubud');

        Sanctum::actingAs($this->sarah);
        $usulanKuta = $this->postJson($this->url(), ['destinasi_id' => $kuta->id])->json('id');
        $usulanUbud = $this->postJson($this->url(), ['destinasi_id' => $ubud->id])->json('id');

        // Sarah memilih Ubud dua kali -> tetap 1 suara.
        $this->postJson($this->url("/$usulanUbud/suara"))->assertOk()->assertJsonPath('jumlah_suara', 1);
        $this->postJson($this->url("/$usulanUbud/suara"))->assertOk()
            ->assertJsonPath('jumlah_suara', 1)
            ->assertJsonPath('saya_memilih', true);

        // Budi memilih Ubud dan Kuta (boleh memilih beberapa usulan).
        Sanctum::actingAs($this->budi);
        $this->postJson($this->url("/$usulanUbud/suara"))->assertJsonPath('jumlah_suara', 2);
        $this->postJson($this->url("/$usulanKuta/suara"))->assertJsonPath('jumlah_suara', 1);

        // Ubud (2 suara) di atas Kuta (1 suara), walaupun Kuta diusulkan lebih dulu.
        $this->getJson($this->url())->assertOk()
            ->assertJsonPath('0.destinasi.nama', 'Ubud')
            ->assertJsonPath('0.jumlah_suara', 2)
            ->assertJsonPath('0.pemilih.0.nama', 'Sarah')
            ->assertJsonPath('0.pemilih.1.nama', 'Budi')
            ->assertJsonPath('1.destinasi.nama', 'Pantai Kuta');

        // Budi membatalkan suara untuk Ubud.
        $this->deleteJson($this->url("/$usulanUbud/suara"))->assertOk()
            ->assertJsonPath('jumlah_suara', 1)
            ->assertJsonPath('saya_memilih', false);
    }

    public function test_bukan_anggota_tidak_bisa_melihat_mengusulkan_atau_memilih(): void
    {
        $kuta = $this->destinasi('Pantai Kuta');
        Sanctum::actingAs($this->sarah);
        $usulan = $this->postJson($this->url(), ['destinasi_id' => $kuta->id])->json('id');

        Sanctum::actingAs($this->ivana);
        $this->getJson($this->url())->assertNotFound();
        $this->postJson($this->url(), ['destinasi_id' => $kuta->id])->assertNotFound();
        $this->postJson($this->url("/$usulan/suara"))->assertNotFound();
        $this->assertDatabaseCount('suara_usulan', 0);
    }

    public function test_hanya_pengusul_atau_pembuat_yang_bisa_menghapus_usulan(): void
    {
        $kuta = $this->destinasi('Pantai Kuta');
        $ubud = $this->destinasi('Ubud');

        Sanctum::actingAs($this->sarah);
        $usulanSarah = $this->postJson($this->url(), ['destinasi_id' => $kuta->id])->json('id');

        Sanctum::actingAs($this->budi);
        $usulanBudi = $this->postJson($this->url(), ['destinasi_id' => $ubud->id])->json('id');
        $this->postJson($this->url("/$usulanBudi/suara"));

        // Budi tidak boleh menghapus usulan Sarah.
        $this->deleteJson($this->url("/$usulanSarah"))->assertForbidden();

        // Sarah (pembuat grup) boleh menghapus usulan Budi; suaranya ikut terhapus.
        Sanctum::actingAs($this->sarah);
        $this->deleteJson($this->url("/$usulanBudi"))->assertOk();
        $this->assertDatabaseCount('suara_usulan', 0);
        $this->getJson($this->url())->assertJsonCount(1);
    }
}
