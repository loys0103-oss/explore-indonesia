<?php

namespace App\Console\Commands;

use App\Models\Admin;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Validator;

/**
 * Membuat akun Admin Utama dari terminal:
 *
 *   php artisan admin:buat
 *
 * Perintah ini MENANYAKAN nama, email, dan kata sandi. Kata sandi diketik
 * tersembunyi (tidak terlihat di layar) dan disimpan ter-hash, jadi tidak
 * pernah tertulis di kode, di file .env, atau di chat.
 *
 * Kalau email sudah terdaftar, perintah ini menawarkan untuk MENGGANTI kata
 * sandinya (berguna kalau admin lupa kata sandi). Semua token lama admin itu
 * ikut dihapus, jadi semua sesi login lama harus masuk ulang.
 */
class BuatAdmin extends Command
{
    protected $signature = 'admin:buat';

    protected $description = 'Membuat akun Admin Utama (atau mengganti kata sandinya)';

    public function handle(): int
    {
        $email = mb_strtolower(trim((string) $this->ask('Email admin')));
        if (Validator::make(['email' => $email], ['email' => 'required|email|max:255'])->fails()) {
            $this->error('Format email belum benar.');

            return self::FAILURE;
        }

        $admin = Admin::whereRaw('lower(email) = ?', [$email])->first();
        if ($admin) {
            if (! $this->confirm("Admin {$email} sudah ada. Ganti kata sandinya?")) {
                $this->info('Tidak ada yang diubah.');

                return self::SUCCESS;
            }
        } else {
            $nama = trim((string) $this->ask('Nama admin', 'Admin Utama'));
            if (mb_strlen($nama) < 3) {
                $this->error('Nama minimal 3 huruf.');

                return self::FAILURE;
            }
        }

        $sandi = (string) $this->secret('Kata sandi (minimal 8 karakter, tidak terlihat saat diketik)');
        if (mb_strlen($sandi) < 8 || strlen($sandi) > 72) {
            $this->error('Kata sandi harus 8 sampai 72 karakter.');

            return self::FAILURE;
        }
        if ($sandi !== (string) $this->secret('Ulangi kata sandi')) {
            $this->error('Kedua kata sandi tidak sama. Tidak ada yang disimpan.');

            return self::FAILURE;
        }

        if ($admin) {
            $admin->update(['password' => $sandi]);   // di-hash otomatis (lihat model)
            $admin->tokens()->delete();
            $this->info("Kata sandi admin {$email} sudah diganti. Semua sesi lama harus masuk ulang.");
        } else {
            Admin::create(['nama' => $nama, 'email' => $email, 'password' => $sandi]);
            $this->info("Akun admin {$email} berhasil dibuat. Silakan masuk di /admin/index.html.");
        }

        return self::SUCCESS;
    }
}
