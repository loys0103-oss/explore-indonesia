<?php

namespace Database\Seeders;

use App\Models\Kuliner;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel kuliner dengan data contoh yang sama
 * dengan DATA_AWAL.kuliner di resources/admin/index.html.
 * Jalankan SETELAH DestinasiSeeder: php artisan db:seed --class=KulinerSeeder
 */
class KulinerSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['nama' => 'Warung Tengger Asli', 'destinasi' => 'TN Bromo Tengger Semeru', 'jenis' => 'Masakan Tradisional', 'hargaRata' => 35000, 'jamBuka' => '06.00 - 20.00', 'rating' => 4.6, 'status' => 'Aktif'],
            ['nama' => 'Bakso Hangat Bromo', 'destinasi' => 'TN Bromo Tengger Semeru', 'jenis' => 'Bakso & Mie', 'hargaRata' => 25000, 'jamBuka' => '07.00 - 21.00', 'rating' => 4.5, 'status' => 'Aktif'],
            ['nama' => 'Cafe & Resto Bromo Hillside', 'destinasi' => 'TN Bromo Tengger Semeru', 'jenis' => 'Kafe & Resto', 'hargaRata' => 75000, 'jamBuka' => '08.00 - 22.00', 'rating' => 4.7, 'status' => 'Aktif'],
        ];

        foreach ($data as $baris) {
            // Kalau nama sudah ada, datanya diperbarui (tidak dobel).
            Kuliner::updateOrCreate(['nama' => $baris['nama']], $baris);
        }
    }
}
