<?php

namespace Database\Seeders;

use App\Models\Destinasi;
use App\Models\Favorit;
use App\Models\Pengguna;
use Illuminate\Database\Seeder;

/**
 * Favorit contoh: Sarah menyukai Raja Ampat & Bromo
 * (sama dengan favorit contoh di aplikasi Flutter sebelumnya).
 * Aman dijalankan ulang: favorit yang sudah ada tidak dobel.
 * Jalankan: php artisan db:seed --class=FavoritSeeder
 */
class FavoritSeeder extends Seeder
{
    public function run(): void
    {
        $sarah = Pengguna::where('email', 'sarah.amanda@email.com')->first();
        if (! $sarah) {
            return;
        }

        foreach (['Kepulauan Raja Ampat', 'TN Bromo Tengger Semeru'] as $nama) {
            $destinasi = Destinasi::where('nama', $nama)->first();
            if ($destinasi) {
                Favorit::firstOrCreate([
                    'pengguna_id' => $sarah->id,
                    'destinasi_id' => $destinasi->id,
                ]);
            }
        }
    }
}
