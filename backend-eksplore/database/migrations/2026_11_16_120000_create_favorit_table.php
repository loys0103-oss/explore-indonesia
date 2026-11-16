<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Langkah 6: tabel "favorit" = destinasi yang disukai seorang pengguna.
 * Satu baris berarti: pengguna X menyukai destinasi Y.
 *
 * Berbeda dengan tabel lain yang terhubung lewat NAMA destinasi, tabel ini
 * memakai id (pengguna_id, destinasi_id), supaya:
 * - mengganti nama destinasi di admin tidak memutus favorit;
 * - kalau pengguna atau destinasi dihapus, favoritnya ikut terhapus
 *   otomatis (cascadeOnDelete).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('favorit', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pengguna_id')->constrained('pengguna')->cascadeOnDelete();
            $table->foreignId('destinasi_id')->constrained('destinasi')->cascadeOnDelete();
            $table->timestamp('dibuat')->useCurrent();       // kapan ditambahkan

            // Satu pengguna tidak bisa memfavoritkan destinasi yang sama dua kali.
            $table->unique(['pengguna_id', 'destinasi_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('favorit');
    }
};
