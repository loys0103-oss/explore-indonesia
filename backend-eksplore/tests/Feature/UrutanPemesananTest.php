<?php

namespace Tests\Feature;

use App\Models\Admin;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

/**
 * Menu Pemesanan admin: pesanan TERBARU di atas
 * (tanggal pesan terbaru dulu; tanggal sama -> id terbesar dulu).
 *
 * Jalankan:  php artisan test --filter=UrutanPemesananTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 */
class UrutanPemesananTest extends TestCase
{
    use RefreshDatabase;

    protected function beforeRefreshingDatabase()
    {
        if (config('database.default') !== 'sqlite' || config('database.connections.sqlite.database') !== ':memory:') {
            $this->fail('Tes harus memakai SQLite :memory: (lihat phpunit.xml), bukan database sungguhan.');
        }
    }

    public function test_api_pemesanan_mengirim_pesanan_terbaru_lebih_dulu(): void
    {
        $baris = fn (int $id, string $tgl) => [
            'id' => $id, 'kode' => "#EXP-$id", 'nama' => 'Tes', 'email' => 'tes@contoh.id',
            'destinasi' => 'Bromo', 'tglKunjung' => '1 Des 2026', 'tglPesan' => $tgl,
            'status' => 'Menunggu Konfirmasi',
        ];
        DB::table('pemesanan')->insert([
            $baris(1, '2025-07-02'),
            $baris(2, '2025-06-15'),   // id lebih besar, tapi dipesan lebih dulu
            $baris(3, '2026-11-24'),
            $baris(4, '2026-11-24'),   // tanggal sama dengan id 3 -> id 4 di atas
        ]);
        Admin::create(['nama' => 'Admin', 'email' => 'admin@contoh.id', 'password' => 'sandi-tes-123']);
        $token = $this->postJson('/api/admin/masuk', ['email' => 'admin@contoh.id', 'password' => 'sandi-tes-123'])->json('token');

        $urutanBenar = [4, 3, 1, 2];
        $this->assertSame($urutanBenar, array_column($this->withToken($token)->getJson('/api/pemesanan')->assertOk()->json(), 'id'));
        $this->assertSame($urutanBenar, array_column($this->withToken($token)->getJson('/api/admin/semua')->assertOk()->json('pemesanan'), 'id'));

        // Setelah status diubah (konfirmasi), urutannya tetap sama.
        $this->withToken($token)->patchJson('/api/pemesanan/1', ['status' => 'Dikonfirmasi'])->assertOk();
        $this->assertSame($urutanBenar, array_column($this->withToken($token)->getJson('/api/pemesanan')->json(), 'id'));

        // Tabel lain tetap urut id terkecil.
        $this->assertSame([], $this->withToken($token)->getJson('/api/admin/semua')->json('destinasi'));
    }
}
