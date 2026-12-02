<?php

namespace Database\Seeders;

use App\Models\Aktivitas;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel aktivitas dengan data contoh yang sama
 * dengan DATA_AWAL.aktivitas di resources/admin/index.html.
 * Jalankan SETELAH DestinasiSeeder: php artisan db:seed --class=AktivitasSeeder
 */
class AktivitasSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['nama' => 'Snorkeling Pasir Timbul', 'destinasi' => 'Kepulauan Raja Ampat', 'harga' => 450000, 'kuota' => 20, 'status' => 'Aktif', 'deskripsi' => 'Snorkeling di perairan jernih dengan terumbu karang dangkal. Alat snorkel & pemandu termasuk.'],
            ['nama' => 'Diving Manta Point', 'destinasi' => 'Kepulauan Raja Ampat', 'harga' => 1500000, 'kuota' => 8, 'status' => 'Aktif', 'deskripsi' => 'Fun dive 2x penyelaman bersama manta ray. Wajib memiliki lisensi selam (min. Open Water).'],
            ['nama' => 'Sewa Perahu Island Hopping', 'destinasi' => 'Kepulauan Raja Ampat', 'harga' => 2500000, 'kuota' => 8, 'status' => 'Aktif', 'deskripsi' => 'Speedboat + kapten untuk keliling Piaynemo, Telaga Bintang, dan Pasir Timbul. Maks. 8 orang.'],
            ['nama' => 'Trekking Bukit Piaynemo', 'destinasi' => 'Kepulauan Raja Ampat', 'harga' => 0, 'kuota' => 100, 'status' => 'Aktif', 'deskripsi' => 'Naik ±320 anak tangga ke puncak panorama. Sudah termasuk tiket masuk.'],
            ['nama' => 'Sunrise Jeep Tour Bromo', 'destinasi' => 'TN Bromo Tengger Semeru', 'harga' => 750000, 'kuota' => 30, 'status' => 'Aktif', 'deskripsi' => 'Jeep menuju Penanjakan untuk melihat matahari terbit, lanjut kawah dan pasir berbisik.'],
            ['nama' => 'Borobudur Heritage Walk', 'destinasi' => 'Candi Borobudur', 'harga' => 150000, 'kuota' => 40, 'status' => 'Aktif', 'deskripsi' => 'Tur jalan kaki bersama pemandu mengenal relief dan sejarah candi.'],
        ];

        foreach ($data as $baris) {
            // Kalau nama sudah ada, datanya diperbarui (tidak dobel).
            Aktivitas::updateOrCreate(['nama' => $baris['nama']], $baris);
        }
    }
}
