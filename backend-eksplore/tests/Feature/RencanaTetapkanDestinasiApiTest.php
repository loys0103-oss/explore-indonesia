<?php

namespace Tests\Feature;

use App\Models\Destinasi;
use App\Models\Pengguna;
use App\Models\Rencana;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Rencana Liburan Bersama — "Tetapkan Destinasi" (keputusan final voting).
 *
 * Jalankan:  php artisan test --filter=RencanaTetapkanDestinasiApiTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 *
 * Skenario (setUp): Sarah (pembuat) & Budi. Usulan Raja Ampat (2 suara)
 * dan Bromo (1 suara).
 */
class RencanaTetapkanDestinasiApiTest extends TestCase
{
    use RefreshDatabase;

    private Pengguna $sarah;

    private Pengguna $budi;

    private Rencana $rencana;

    private int $rajaAmpat;

    private int $bromo;

    private int $destinasiLain;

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

        $this->rencana = Rencana::create(['nama' => 'Liburan Bersama', 'pembuat_id' => $this->sarah->id]);
        $this->rencana->anggota()->create(['pengguna_id' => $this->sarah->id, 'peran' => 'Pembuat']);
        $this->rencana->anggota()->create(['pengguna_id' => $this->budi->id]);

        $raja = $this->destinasi('Raja Ampat');
        $bromo = $this->destinasi('Bromo');
        $this->destinasiLain = $this->destinasi('Borobudur')->id;

        $u1 = $this->rencana->usulan()->create(['destinasi_id' => $raja->id, 'pengusul_id' => $this->sarah->id]);
        $u2 = $this->rencana->usulan()->create(['destinasi_id' => $bromo->id, 'pengusul_id' => $this->budi->id]);
        $u1->suara()->create(['pengguna_id' => $this->sarah->id]);
        $u1->suara()->create(['pengguna_id' => $this->budi->id]);
        $u2->suara()->create(['pengguna_id' => $this->budi->id]);
        $this->rajaAmpat = $u1->id;
        $this->bromo = $u2->id;
    }

    private function pengguna(string $nama): Pengguna
    {
        return Pengguna::create([
            'nama' => $nama, 'email' => strtolower($nama).'@contoh.id', 'hp' => '0812',
            'bergabung' => '2026-12-01', 'status' => 'Aktif',
        ]);
    }

    private function destinasi(string $nama): Destinasi
    {
        return Destinasi::create([
            'nama' => $nama, 'provinsi' => 'Indonesia', 'kategori' => 'Alam',
            'harga' => 100000, 'rating' => 4.5, 'status' => 'Aktif',
        ]);
    }

    private function url(string $akhir = ''): string
    {
        return "/api/akun/rencana/{$this->rencana->id}".$akhir;
    }

    public function test_pembuat_menetapkan_destinasi_dan_voting_ditutup(): void
    {
        Sanctum::actingAs($this->sarah);

        // Sebelum ditetapkan: voting terbuka, belum ada yang terpilih.
        $this->getJson($this->url('/usulan'))->assertOk()
            ->assertJsonPath('0.terpilih', false)
            ->assertJsonPath('0.voting_ditutup', false);

        // Sarah menetapkan BROMO (bukan yang suaranya terbanyak) -> naik ke atas.
        $this->postJson($this->url("/usulan/{$this->bromo}/tetapkan"))->assertOk()
            ->assertJsonPath('0.id', $this->bromo)
            ->assertJsonPath('0.terpilih', true)
            ->assertJsonPath('0.voting_ditutup', true)
            ->assertJsonPath('1.terpilih', false);

        // Detail rencana ikut menampilkan destinasi terpilih.
        $this->getJson($this->url())->assertOk()
            ->assertJsonPath('destinasi_terpilih', 'Bromo');

        // Boleh mengganti pilihan.
        $this->postJson($this->url("/usulan/{$this->rajaAmpat}/tetapkan"))->assertOk()
            ->assertJsonPath('0.id', $this->rajaAmpat)
            ->assertJsonPath('0.terpilih', true);
    }

    public function test_anggota_biasa_tidak_bisa_menetapkan_atau_membuka(): void
    {
        Sanctum::actingAs($this->budi);
        $this->postJson($this->url("/usulan/{$this->rajaAmpat}/tetapkan"))->assertForbidden();
        $this->deleteJson($this->url('/tetapkan'))->assertForbidden();
    }

    public function test_setelah_ditutup_suara_dan_usulan_tidak_bisa_diubah(): void
    {
        Sanctum::actingAs($this->sarah);
        $this->postJson($this->url("/usulan/{$this->rajaAmpat}/tetapkan"))->assertOk();

        Sanctum::actingAs($this->budi);
        $pesan = 'Voting sudah ditutup karena destinasi sudah ditetapkan. Pembuat rencana bisa membuka voting lagi.';
        $this->postJson($this->url("/usulan/{$this->bromo}/suara"))->assertStatus(409)->assertJsonPath('message', $pesan);
        $this->deleteJson($this->url("/usulan/{$this->rajaAmpat}/suara"))->assertStatus(409);
        $this->postJson($this->url('/usulan'), ['destinasi_id' => $this->destinasiLain])->assertStatus(409);
        $this->deleteJson($this->url("/usulan/{$this->bromo}"))->assertStatus(409);

        // Melihat daftar tetap boleh.
        $this->getJson($this->url('/usulan'))->assertOk()->assertJsonCount(2);
    }

    public function test_buka_voting_lagi(): void
    {
        Sanctum::actingAs($this->sarah);
        $this->postJson($this->url("/usulan/{$this->bromo}/tetapkan"))->assertOk();

        $this->deleteJson($this->url('/tetapkan'))->assertOk()
            ->assertJsonPath('0.id', $this->rajaAmpat)          // kembali urut suara terbanyak
            ->assertJsonPath('0.terpilih', false)
            ->assertJsonPath('0.voting_ditutup', false);

        $this->getJson($this->url())->assertJsonPath('destinasi_terpilih', null);

        // Voting jalan lagi.
        Sanctum::actingAs($this->budi);
        $this->deleteJson($this->url("/usulan/{$this->rajaAmpat}/suara"))->assertOk();
    }

    public function test_usulan_rencana_lain_tidak_bisa_ditetapkan(): void
    {
        $lain = Rencana::create(['nama' => 'Lain', 'pembuat_id' => $this->budi->id]);
        $lain->anggota()->create(['pengguna_id' => $this->budi->id, 'peran' => 'Pembuat']);
        $usulanLain = $lain->usulan()->create(['destinasi_id' => $this->destinasiLain, 'pengusul_id' => $this->budi->id]);

        Sanctum::actingAs($this->sarah);
        $this->postJson($this->url("/usulan/{$usulanLain->id}/tetapkan"))->assertNotFound();
    }
}
