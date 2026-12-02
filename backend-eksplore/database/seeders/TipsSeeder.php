<?php

namespace Database\Seeders;

use App\Models\Tips;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel tips dengan data contoh yang sama
 * dengan DATA_AWAL.tips di resources/admin/index.html.
 * Jalankan: php artisan db:seed --class=TipsSeeder
 */
class TipsSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['judul' => 'Panduan Wisata Ramah Lingkungan', 'kategori' => 'Ramah Lingkungan', 'ringkasan' => 'Tips menjaga kelestarian terumbu karang saat snorkeling dan diving.', 'status' => 'Terbit'],
            ['judul' => 'Persiapan Melihat Sunrise di Bromo', 'kategori' => 'Tips Perjalanan', 'ringkasan' => 'Jam berangkat, pakaian hangat, dan barang yang wajib dibawa.', 'status' => 'Terbit'],
            ['judul' => 'Etika Berkunjung ke Pura dan Candi Suci', 'kategori' => 'Budaya', 'ringkasan' => 'Aturan berpakaian dan sikap saat mengunjungi tempat ibadah.', 'status' => 'Draf'],
        ];

        foreach ($data as $baris) {
            // Kalau judul sudah ada, datanya diperbarui (tidak dobel).
            Tips::updateOrCreate(['judul' => $baris['judul']], $baris);
        }
    }
}
