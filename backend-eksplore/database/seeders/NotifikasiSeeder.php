<?php

namespace Database\Seeders;

use App\Models\Notifikasi;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel notifikasi dengan data contoh yang sama
 * dengan DATA_AWAL.notifikasi di resources/admin/index.html.
 * Jalankan: php artisan db:seed --class=NotifikasiSeeder
 */
class NotifikasiSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['judul' => 'Pesanan dikonfirmasi', 'pesan' => 'Pesanan #EXP-2025-0517 telah dikonfirmasi. Tunjukkan kode QR di pintu masuk pelabuhan Waisai.', 'tujuan' => 'Pengguna tertentu', 'tanggal' => '2025-07-03'],
            ['judul' => 'Promo Phinisi & Diving', 'pesan' => 'Gunakan kode promo NUSANTARA30 untuk pemesanan tur kapal phinisi & diving hingga akhir bulan.', 'tujuan' => 'Semua pengguna', 'tanggal' => '2025-07-01'],
            ['judul' => 'Bagikan ulasanmu', 'pesan' => 'Bantu wisatawan lain dengan membagikan ulasan dan foto kenangan terbaik Anda di Candi Borobudur Heritage Walk!', 'tujuan' => 'Pengguna tertentu', 'tanggal' => '2025-06-07'],
        ];

        foreach ($data as $baris) {
            // Kalau judul sudah ada, datanya diperbarui (tidak dobel).
            Notifikasi::updateOrCreate(['judul' => $baris['judul']], $baris);
        }
    }
}
