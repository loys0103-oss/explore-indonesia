<?php

namespace Database\Seeders;

use App\Models\Pengguna;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel pengguna dengan data contoh yang sama
 * dengan DATA_AWAL.pengguna di resources/admin/index.html.
 * Jalankan: php artisan db:seed --class=PenggunaSeeder
 */
class PenggunaSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['nama' => 'Sarah Amanda', 'email' => 'sarah.amanda@email.com', 'hp' => '+62 812-3456-7890', 'bergabung' => '2025-03-14', 'status' => 'Aktif'],
            ['nama' => 'Budi Santoso', 'email' => 'budi.santoso@email.com', 'hp' => '+62 812-3456-7890', 'bergabung' => '2025-04-02', 'status' => 'Aktif'],
            ['nama' => 'Ivana', 'email' => 'ivana@email.com', 'hp' => '+62 812-1111-2222', 'bergabung' => '2025-05-10', 'status' => 'Aktif'],
            ['nama' => 'Aurel Dina', 'email' => 'aurel.dina@email.com', 'hp' => '+62 813-2222-3333', 'bergabung' => '2025-06-01', 'status' => 'Aktif'],
            ['nama' => 'Kevin Pangemanan', 'email' => 'kevin.p@email.com', 'hp' => '+62 852-4444-5555', 'bergabung' => '2025-06-15', 'status' => 'Diblokir'],
        ];

        foreach ($data as $baris) {
            // Kalau email sudah ada, datanya diperbarui (tidak dobel).
            $pengguna = Pengguna::updateOrCreate(['email' => $baris['email']], $baris);

            // Kata sandi contoh untuk mencoba login dari Flutter (di-hash
            // otomatis). Kata sandi yang sudah ada tidak ditimpa.
            if (! $pengguna->password) {
                $pengguna->update(['password' => 'jelajah123']);
            }
        }
    }
}
