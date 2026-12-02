<?php

namespace Database\Seeders;

use App\Models\Pemesanan;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel pemesanan dengan data contoh yang sama
 * dengan DATA_AWAL.pemesanan di resources/admin/index.html.
 * Jalankan SETELAH DestinasiSeeder: php artisan db:seed --class=PemesananSeeder
 */
class PemesananSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['kode' => '#RB123456', 'nama' => 'Ivana', 'email' => 'ivana@email.com', 'hp' => '+62 812-1111-2222', 'destinasi' => 'Kepulauan Raja Ampat', 'tglPesan' => '2025-07-10', 'tglKunjung' => '12–15 Juli 2025', 'jumlah' => 2, 'total' => 2250000, 'metode' => 'BCA Virtual Account', 'status' => 'Dikonfirmasi'],
            ['kode' => '#EXP-2025-0517', 'nama' => 'Sarah Amanda', 'email' => 'sarah.amanda@email.com', 'hp' => '+62 812-3456-7890', 'destinasi' => 'Kepulauan Raja Ampat', 'tglPesan' => '2025-07-02', 'tglKunjung' => '20 Juli 2025', 'jumlah' => 3, 'total' => 3325000, 'metode' => 'BCA Virtual Account', 'status' => 'Dikonfirmasi'],
            ['kode' => '#EXP-2025-0521', 'nama' => 'Budi Santoso', 'email' => 'budi.santoso@email.com', 'hp' => '+62 812-3456-7890', 'destinasi' => 'TN Bromo Tengger Semeru', 'tglPesan' => '2025-07-11', 'tglKunjung' => '18 Juli 2025', 'jumlah' => 2, 'total' => 1500000, 'metode' => 'QRIS', 'status' => 'Menunggu Pembayaran'],
            ['kode' => '#EXP-2025-0524', 'nama' => 'Aurel Dina', 'email' => 'aurel.dina@email.com', 'hp' => '+62 813-2222-3333', 'destinasi' => 'Candi Borobudur', 'tglPesan' => '2025-07-12', 'tglKunjung' => '25 Juli 2025', 'jumlah' => 4, 'total' => 200000, 'metode' => 'GoPay', 'status' => 'Menunggu Konfirmasi'],
            ['kode' => '#EXP-2025-0488', 'nama' => 'Kevin Pangemanan', 'email' => 'kevin.p@email.com', 'hp' => '+62 852-4444-5555', 'destinasi' => 'Danau Toba & Samosir', 'tglPesan' => '2025-06-20', 'tglKunjung' => '1 Juli 2025', 'jumlah' => 2, 'total' => 300000, 'metode' => 'Mandiri Virtual Account', 'status' => 'Dibatalkan'],
            ['kode' => '#EXP-2025-0530', 'nama' => 'Michael Tumbelaka', 'email' => 'michael.t@email.com', 'hp' => '+62 821-6666-7777', 'destinasi' => 'Taman Laut Bunaken', 'tglPesan' => '2025-07-13', 'tglKunjung' => '27 Juli 2025', 'jumlah' => 2, 'total' => 900000, 'metode' => 'BRI Virtual Account (BRIVA)', 'status' => 'Gagal'],
            ['kode' => '#EXP-2025-0402', 'nama' => 'Rina Wulandari', 'email' => 'rina.w@email.com', 'hp' => '+62 811-8888-9999', 'destinasi' => 'Candi Borobudur', 'tglPesan' => '2025-05-28', 'tglKunjung' => '5 Juni 2025', 'jumlah' => 3, 'total' => 150000, 'metode' => 'ShopeePay & OVO', 'status' => 'Selesai'],
        ];

        foreach ($data as $baris) {
            // Kalau kode booking sudah ada, datanya diperbarui (tidak dobel).
            Pemesanan::updateOrCreate(['kode' => $baris['kode']], $baris);
        }
    }
}
