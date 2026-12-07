<?php

namespace Tests\Feature;

use App\Models\Pengguna;
use App\Models\Rencana;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Rencana Liburan Bersama — Langkah 4: API pengeluaran & pembagian biaya.
 *
 * Jalankan:  php artisan test --filter=RencanaPengeluaranApiTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 */
class RencanaPengeluaranApiTest extends TestCase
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
        return "/api/akun/rencana/{$this->rencana->id}/pengeluaran".$akhir;
    }

    public function test_mencatat_pengeluaran_dan_menghitung_pembagian(): void
    {
        Sanctum::actingAs($this->sarah);
        $this->postJson($this->url(), [
            'judul' => 'Sewa mobil', 'kategori' => 'Transportasi', 'jumlah' => 600000,
        ])->assertCreated()->assertJsonPath('daftar.0.pembayar.nama', 'Sarah');

        // Sarah mencatat bahwa BUDI yang membayar hotel.
        $this->postJson($this->url(), [
            'judul' => 'Hotel', 'kategori' => 'Penginapan', 'jumlah' => 300000,
            'pembayar_id' => $this->budi->id, 'tanggal' => '2026-12-20',
        ])->assertCreated();

        Sanctum::actingAs($this->ivana);
        $this->getJson($this->url())->assertOk()
            ->assertJsonCount(2, 'daftar')
            ->assertJsonPath('daftar.0.judul', 'Hotel')            // terakhir dicatat di atas
            ->assertJsonPath('daftar.0.bisa_diubah', false)        // Ivana bukan pembayar/pembuat
            ->assertJsonPath('pembagian.total', 900000)
            ->assertJsonPath('pembagian.per_orang', 300000)
            ->assertJsonPath('pembagian.penyelesaian.0.dari.nama', 'Ivana')
            ->assertJsonPath('pembagian.penyelesaian.0.ke.nama', 'Sarah')
            ->assertJsonPath('pembagian.penyelesaian.0.jumlah', 300000);
    }

    public function test_isian_salah_ditolak(): void
    {
        Sanctum::actingAs($this->sarah);

        $this->postJson($this->url(), ['judul' => '', 'jumlah' => 0, 'kategori' => 'Belanja'])
            ->assertStatus(422)
            ->assertJsonPath('errors.judul.0', 'Nama pengeluaran wajib diisi.')
            ->assertJsonPath('errors.jumlah.0', 'Jumlah minimal Rp1.')
            ->assertJsonPath('errors.kategori.0', 'Kategori harus Transportasi, Penginapan, Makan, Tiket, atau Lainnya.');

        // Pembayar harus anggota grup.
        $this->postJson($this->url(), ['judul' => 'Tiket', 'jumlah' => 50000, 'pembayar_id' => $this->kevin->id])
            ->assertStatus(422)
            ->assertJsonPath('errors.pembayar_id.0', 'Pembayar harus anggota rencana ini.');
    }

    public function test_bukan_anggota_tidak_bisa_melihat_atau_mencatat(): void
    {
        Sanctum::actingAs($this->kevin);

        $this->getJson($this->url())->assertNotFound();
        $this->postJson($this->url(), ['judul' => 'Tiket', 'jumlah' => 50000])->assertNotFound();
    }

    public function test_hanya_pembayar_atau_pembuat_yang_bisa_mengubah_dan_menghapus(): void
    {
        Sanctum::actingAs($this->budi);
        $id = $this->postJson($this->url(), ['judul' => 'Makan malam', 'kategori' => 'Makan', 'jumlah' => 150000])
            ->json('daftar.0.id');

        // Ivana tidak boleh.
        Sanctum::actingAs($this->ivana);
        $this->putJson($this->url("/$id"), ['judul' => 'Ubah', 'jumlah' => 1])->assertForbidden();
        $this->deleteJson($this->url("/$id"))->assertForbidden();

        // Budi (pembayar) boleh mengubah.
        Sanctum::actingAs($this->budi);
        $this->putJson($this->url("/$id"), ['judul' => 'Makan malam seafood', 'kategori' => 'Makan', 'jumlah' => 180000])
            ->assertOk()
            ->assertJsonPath('daftar.0.jumlah', 180000)
            ->assertJsonPath('pembagian.total', 180000);

        // Sarah (pembuat grup) boleh menghapus.
        Sanctum::actingAs($this->sarah);
        $this->deleteJson($this->url("/$id"))->assertOk()
            ->assertJsonCount(0, 'daftar')
            ->assertJsonPath('pembagian.total', 0);
    }
}
