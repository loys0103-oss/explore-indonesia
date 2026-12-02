<?php

namespace Database\Seeders;

use App\Models\Ulasan;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel ulasan dengan data contoh yang sama
 * dengan DATA_AWAL.ulasan di resources/admin/index.html.
 * Jalankan SETELAH DestinasiSeeder: php artisan db:seed --class=UlasanSeeder
 */
class UlasanSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['nama' => 'Rina Wulandari', 'destinasi' => 'Candi Borobudur', 'rating' => 5, 'komentar' => 'Pemandunya ramah dan penjelasan reliefnya seru sekali!', 'tanggal' => '2025-06-07', 'status' => 'Tampil'],
            ['nama' => 'Sarah Amanda', 'destinasi' => 'Kepulauan Raja Ampat', 'rating' => 5, 'komentar' => 'Air lautnya jernih banget, Piaynemo wajib didatangi.', 'tanggal' => '2025-07-22', 'status' => 'Tampil'],
            ['nama' => 'Akun Anonim', 'destinasi' => 'Nusa Penida', 'rating' => 1, 'komentar' => 'Promo murah klik link ini www.spam-link.xyz', 'tanggal' => '2025-07-15', 'status' => 'Disembunyikan'],
        ];

        foreach ($data as $baris) {
            // Kalau ulasan dari orang yang sama untuk destinasi yang sama sudah ada, diperbarui (tidak dobel).
            Ulasan::updateOrCreate(['nama' => $baris['nama'], 'destinasi' => $baris['destinasi']], $baris);
        }
    }
}
