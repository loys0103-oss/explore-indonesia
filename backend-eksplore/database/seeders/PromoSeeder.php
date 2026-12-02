<?php

namespace Database\Seeders;

use App\Models\Promo;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel promo dengan data contoh yang sama
 * dengan DATA_AWAL.promo di resources/admin/index.html.
 * Jalankan: php artisan db:seed --class=PromoSeeder
 */
class PromoSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['kode' => 'NUSANTARA30', 'diskon' => 30, 'untuk' => 'Tur kapal phinisi & diving', 'berlaku' => '2025-07-31', 'kuota' => 200, 'terpakai' => 84, 'aktif' => true],
            ['kode' => 'DISKONPESONA', 'diskon' => 15, 'untuk' => 'Semua destinasi', 'berlaku' => '2025-08-17', 'kuota' => 500, 'terpakai' => 212, 'aktif' => true],
        ];

        foreach ($data as $baris) {
            // Kalau kode sudah ada, datanya diperbarui (tidak dobel).
            Promo::updateOrCreate(['kode' => $baris['kode']], $baris);
        }
    }
}
