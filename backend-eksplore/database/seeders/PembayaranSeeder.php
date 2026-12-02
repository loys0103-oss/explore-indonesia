<?php

namespace Database\Seeders;

use App\Models\Pembayaran;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel pembayaran dengan data contoh yang sama
 * dengan DATA_AWAL.pembayaran di resources/admin/index.html.
 * Jalankan: php artisan db:seed --class=PembayaranSeeder
 */
class PembayaranSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['nama' => 'BCA Virtual Account', 'jenis' => 'Virtual Account', 'biaya' => 4000, 'aktif' => true],
            ['nama' => 'Mandiri Virtual Account', 'jenis' => 'Virtual Account', 'biaya' => 4000, 'aktif' => true],
            ['nama' => 'BNI Virtual Account', 'jenis' => 'Virtual Account', 'biaya' => 4000, 'aktif' => true],
            ['nama' => 'BRI Virtual Account (BRIVA)', 'jenis' => 'Virtual Account', 'biaya' => 4000, 'aktif' => true],
            ['nama' => 'QRIS', 'jenis' => 'QR Code', 'biaya' => 0, 'aktif' => true],
            ['nama' => 'GoPay', 'jenis' => 'E-Wallet', 'biaya' => 1500, 'aktif' => true],
            ['nama' => 'ShopeePay & OVO', 'jenis' => 'E-Wallet', 'biaya' => 1500, 'aktif' => false],
        ];

        foreach ($data as $baris) {
            // Kalau nama sudah ada, datanya diperbarui (tidak dobel).
            Pembayaran::updateOrCreate(['nama' => $baris['nama']], $baris);
        }
    }
}
