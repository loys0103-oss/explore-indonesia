<?php

namespace Tests\Unit;

use App\Support\PembagianBiaya;
use PHPUnit\Framework\TestCase;

/**
 * Rencana Liburan Bersama — Langkah 4: rumus pembagian biaya.
 * Jalankan:  php artisan test --filter=PembagianBiayaTest
 */
class PembagianBiayaTest extends TestCase
{
    private const ANGGOTA = [1 => 'Sarah', 2 => 'Budi', 3 => 'Ivana'];

    public function test_contoh_tiga_teman(): void
    {
        $hasil = PembagianBiaya::hitung(self::ANGGOTA, [
            ['pembayar_id' => 1, 'jumlah' => 600000],   // Sarah: sewa mobil
            ['pembayar_id' => 2, 'jumlah' => 300000],   // Budi: hotel
        ]);

        $this->assertSame(900000, $hasil['total']);
        $this->assertSame(300000, $hasil['per_orang']);
        $this->assertSame([300000, 0, -300000], array_column($hasil['orang'], 'saldo'));
        $this->assertSame([[
            'dari' => ['pengguna_id' => 3, 'nama' => 'Ivana'],
            'ke' => ['pengguna_id' => 1, 'nama' => 'Sarah'],
            'jumlah' => 300000,
        ]], $hasil['penyelesaian']);
    }

    public function test_sisa_pembagian_rupiah_tetap_pas(): void
    {
        // Rp100.000 / 3 = 33.333 sisa 1 -> orang pertama menanggung Rp33.334.
        $hasil = PembagianBiaya::hitung(self::ANGGOTA, [['pembayar_id' => 2, 'jumlah' => 100000]]);

        $this->assertSame([33334, 33333, 33333], array_column($hasil['orang'], 'bagian'));
        $this->assertSame(0, array_sum(array_column($hasil['orang'], 'saldo')));
        $this->assertSame(100000 - 33333, array_sum(array_column($hasil['penyelesaian'], 'jumlah')));
    }

    public function test_lima_teman_transfer_sesedikit_mungkin(): void
    {
        $lima = self::ANGGOTA + [4 => 'Aurel', 5 => 'Kevin'];
        $hasil = PembagianBiaya::hitung($lima, [
            ['pembayar_id' => 1, 'jumlah' => 1500000],  // transportasi
            ['pembayar_id' => 2, 'jumlah' => 1000000],  // penginapan
        ]);

        // 2.500.000 / 5 = 500.000. Sarah +1.000.000, Budi +500.000, tiga lainnya -500.000.
        $this->assertSame(500000, $hasil['per_orang']);
        $this->assertCount(3, $hasil['penyelesaian']);
        foreach ($hasil['penyelesaian'] as $t) {
            $this->assertSame(500000, $t['jumlah']);
        }
    }

    public function test_tanpa_pengeluaran_tidak_ada_transfer(): void
    {
        $hasil = PembagianBiaya::hitung(self::ANGGOTA, []);

        $this->assertSame(0, $hasil['total']);
        $this->assertSame([], $hasil['penyelesaian']);
    }

    public function test_pembayar_yang_sudah_keluar_tetap_dikembalikan_uangnya(): void
    {
        $hasil = PembagianBiaya::hitung(
            [1 => 'Sarah', 2 => 'Budi'],
            [['pembayar_id' => 9, 'jumlah' => 200000]],
            [9 => 'Ivana'],
        );

        $ivana = $hasil['orang'][2];
        $this->assertFalse($ivana['masih_anggota']);
        $this->assertSame(200000, $ivana['saldo']);
        $this->assertSame(200000, array_sum(array_column($hasil['penyelesaian'], 'jumlah')));
    }
}
