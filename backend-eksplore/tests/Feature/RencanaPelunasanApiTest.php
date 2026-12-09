<?php

namespace Tests\Feature;

use App\Models\Pengguna;
use App\Models\Rencana;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Rencana Liburan Bersama — "Tandai Lunas" pada daftar siapa bayar ke siapa.
 *
 * Jalankan:  php artisan test --filter=RencanaPelunasanApiTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 *
 * Skenario dasar (dibuat di setUp):
 *   Sarah bayar mobil Rp600.000, Budi bayar hotel Rp300.000, Ivana belum bayar.
 *   Total Rp900.000 / 3 = Rp300.000 per orang -> Ivana harus transfer Rp300.000 ke Sarah.
 */
class RencanaPelunasanApiTest extends TestCase
{
    use RefreshDatabase;

    private Pengguna $sarah;

    private Pengguna $budi;

    private Pengguna $ivana;

    private Pengguna $kevin;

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
        $this->ivana = $this->pengguna('Ivana');
        $this->kevin = $this->pengguna('Kevin');   // BUKAN anggota grup

        $this->rencana = Rencana::create(['nama' => 'Liburan Bersama', 'pembuat_id' => $this->sarah->id]);
        $this->rencana->anggota()->create(['pengguna_id' => $this->sarah->id, 'peran' => 'Pembuat']);
        $this->rencana->anggota()->create(['pengguna_id' => $this->budi->id]);
        $this->rencana->anggota()->create(['pengguna_id' => $this->ivana->id]);

        $this->rencana->pengeluaran()->create(['judul' => 'Mobil', 'jumlah' => 600000, 'pembayar_id' => $this->sarah->id]);
        $this->rencana->pengeluaran()->create(['judul' => 'Hotel', 'jumlah' => 300000, 'pembayar_id' => $this->budi->id]);
    }

    private function pengguna(string $nama): Pengguna
    {
        return Pengguna::create([
            'nama' => $nama, 'email' => strtolower($nama).'@contoh.id', 'hp' => '0812',
            'bergabung' => '2026-12-01', 'status' => 'Aktif',
        ]);
    }

    private function url(string $akhir = ''): string
    {
        return "/api/akun/rencana/{$this->rencana->id}/pelunasan".$akhir;
    }

    private function lunasIvanaKeSarah(int $jumlah = 300000)
    {
        return $this->postJson($this->url(), [
            'dari_id' => $this->ivana->id, 'ke_id' => $this->sarah->id, 'jumlah' => $jumlah,
        ]);
    }

    public function test_menandai_lunas_menghapus_baris_dari_daftar_transfer(): void
    {
        Sanctum::actingAs($this->sarah);
        $this->getJson("/api/akun/rencana/{$this->rencana->id}/pengeluaran")->assertOk()
            ->assertJsonCount(1, 'pembagian.penyelesaian')
            ->assertJsonPath('pembagian.semua_lunas', false)
            ->assertJsonCount(0, 'pelunasan');

        // Sarah (penerima) menandai uang dari Ivana sudah masuk.
        $this->lunasIvanaKeSarah()->assertCreated()
            ->assertJsonCount(0, 'pembagian.penyelesaian')
            ->assertJsonPath('pembagian.semua_lunas', true)
            ->assertJsonPath('pelunasan.0.dari.nama', 'Ivana')
            ->assertJsonPath('pelunasan.0.ke.nama', 'Sarah')
            ->assertJsonPath('pelunasan.0.jumlah', 300000)
            ->assertJsonPath('pelunasan.0.bisa_dibatalkan', true);

        // Anggota lain melihat hal yang sama.
        Sanctum::actingAs($this->budi);
        $this->getJson("/api/akun/rencana/{$this->rencana->id}/pengeluaran")->assertOk()
            ->assertJsonPath('pembagian.semua_lunas', true)
            ->assertJsonPath('pelunasan.0.bisa_dibatalkan', false);   // Budi tidak terlibat
    }

    public function test_pengirim_juga_boleh_menandai_dan_boleh_dicicil(): void
    {
        Sanctum::actingAs($this->ivana);
        $this->lunasIvanaKeSarah(100000)->assertCreated()
            ->assertJsonPath('pembagian.penyelesaian.0.jumlah', 200000)   // sisa
            ->assertJsonPath('pembagian.semua_lunas', false);
    }

    public function test_hanya_pengirim_atau_penerima_yang_boleh_menandai(): void
    {
        Sanctum::actingAs($this->budi);
        $this->lunasIvanaKeSarah()->assertForbidden();

        Sanctum::actingAs($this->kevin);      // bukan anggota grup
        $this->lunasIvanaKeSarah()->assertNotFound();
    }

    public function test_jumlah_tidak_boleh_melebihi_yang_perlu_dilunasi(): void
    {
        Sanctum::actingAs($this->ivana);
        $this->lunasIvanaKeSarah(300001)->assertStatus(422)
            ->assertJsonPath('errors.jumlah.0', 'Jumlah melebihi yang perlu dilunasi (maksimal Rp300.000).');

        // Arah terbalik: Sarah tidak berutang ke Ivana.
        $this->postJson($this->url(), [
            'dari_id' => $this->sarah->id, 'ke_id' => $this->ivana->id, 'jumlah' => 1000,
        ])->assertStatus(422)
            ->assertJsonPath('errors.jumlah.0', 'Tidak ada transfer yang perlu dilunasi antara kedua orang ini.');

        // Setelah lunas, tidak bisa ditandai lunas lagi.
        $this->lunasIvanaKeSarah()->assertCreated();
        $this->lunasIvanaKeSarah()->assertStatus(422);

        // Pengirim = penerima ditolak.
        $this->postJson($this->url(), [
            'dari_id' => $this->ivana->id, 'ke_id' => $this->ivana->id, 'jumlah' => 1000,
        ])->assertStatus(422)
            ->assertJsonPath('errors.ke_id.0', 'Pengirim dan penerima tidak boleh orang yang sama.');
    }

    public function test_membatalkan_tanda_lunas(): void
    {
        Sanctum::actingAs($this->ivana);
        $id = $this->lunasIvanaKeSarah()->json('pelunasan.0.id');

        // Budi tidak terlibat dan bukan pembuat -> ditolak.
        Sanctum::actingAs($this->budi);
        $this->deleteJson($this->url("/$id"))->assertForbidden();

        // Sarah (penerima & pembuat) boleh membatalkan -> transfer muncul lagi.
        Sanctum::actingAs($this->sarah);
        $this->deleteJson($this->url("/$id"))->assertOk()
            ->assertJsonCount(0, 'pelunasan')
            ->assertJsonPath('pembagian.semua_lunas', false)
            ->assertJsonPath('pembagian.penyelesaian.0.jumlah', 300000);

        $this->deleteJson($this->url("/$id"))->assertNotFound();
    }

    public function test_pengeluaran_baru_setelah_lunas_dihitung_lagi(): void
    {
        Sanctum::actingAs($this->sarah);
        $this->lunasIvanaKeSarah()->assertCreated();

        // Budi bayar makan Rp90.000 -> masing-masing Rp30.000,
        // Sarah & Ivana kini berutang Rp30.000 ke Budi.
        $this->postJson("/api/akun/rencana/{$this->rencana->id}/pengeluaran", [
            'judul' => 'Makan', 'jumlah' => 90000, 'pembayar_id' => $this->budi->id,
        ])->assertCreated()
            ->assertJsonPath('pembagian.semua_lunas', false)
            ->assertJsonCount(2, 'pembagian.penyelesaian')
            ->assertJsonPath('pembagian.penyelesaian.0.ke.nama', 'Budi')
            ->assertJsonPath('pembagian.penyelesaian.0.jumlah', 30000)
            ->assertJsonPath('pembagian.penyelesaian.1.jumlah', 30000);
    }
}
