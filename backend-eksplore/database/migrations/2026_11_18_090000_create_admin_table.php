<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Tahap 7 (mengunci admin): tabel "admin" berisi akun Admin Utama.
 *
 * Sengaja TERPISAH dari tabel "pengguna" (wisatawan), supaya wisatawan
 * tidak pernah bisa menjadi admin, dan akun admin tidak muncul di menu
 * Pengguna.
 *
 * Akun admin TIDAK dibuat dari kode/seeder, tetapi lewat perintah
 *   php artisan admin:buat
 * yang menanyakan kata sandi di terminal (lihat app/Console/Commands/BuatAdmin.php).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('admin', function (Blueprint $table) {
            $table->id();
            $table->string('nama');
            $table->string('email')->unique();
            $table->string('password');          // selalu disimpan ter-hash (bcrypt)
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('admin');
    }
};
