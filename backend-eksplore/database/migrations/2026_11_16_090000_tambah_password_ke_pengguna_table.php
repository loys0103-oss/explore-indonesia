<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;

/**
 * Langkah 5 (akun wisatawan): menambah kolom "password" ke tabel pengguna.
 *
 * - Yang disimpan BUKAN kata sandi asli, tetapi hash bcrypt
 *   (contoh: '$2y$12$...'), jadi admin pun tidak bisa membacanya.
 * - Kolom boleh kosong (nullable): pengguna tanpa password tidak bisa login.
 * - Pengguna contoh yang SUDAH ada (Sarah, Budi, dst.) diberi kata sandi
 *   contoh 'jelajah123' (sama dengan akun contoh di Flutter), supaya bisa
 *   dipakai untuk mencoba login. Pengguna baru memilih kata sandinya sendiri
 *   saat mendaftar dari aplikasi.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pengguna', function (Blueprint $table) {
            $table->string('password')->nullable()->after('hp');
        });

        DB::table('pengguna')
            ->whereNull('password')
            ->update(['password' => Hash::make('jelajah123')]);
    }

    public function down(): void
    {
        Schema::table('pengguna', function (Blueprint $table) {
            $table->dropColumn('password');
        });
    }
};
