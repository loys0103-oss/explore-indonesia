<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Menambah kolom yang dibutuhkan aplikasi Flutter ke tabel "destinasi".
 * Semua kolom boleh kosong, supaya destinasi lama tetap sah.
 * Nama kolom memakai gaya yang sama dengan tabel lain (mis. "jamBuka" di kuliner).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('destinasi', function (Blueprint $table) {
            $table->string('ringkasan')->nullable();                // satu baris, mis. 'Kaldera Vulkanik Aktif'
            $table->string('jamBuka')->nullable();                  // mis. '06.00 - 18.00 WIT'
            $table->decimal('latitude', 10, 7)->nullable();         // mis. -7.9425 (untuk Google Maps)
            $table->decimal('longitude', 10, 7)->nullable();        // mis. 112.9530
            $table->json('label')->nullable();                      // daftar, mis. ["Bahari","UNESCO"]
            $table->string('subkategori')->nullable();              // 'Gunung' / 'Air Terjun' / 'Danau' / 'Hutan' / 'Bukit'
            $table->string('foto')->nullable();                     // nama file di assets Flutter, mis. 'bromo.jpg'
        });
    }

    public function down(): void
    {
        Schema::table('destinasi', function (Blueprint $table) {
            $table->dropColumn(['ringkasan', 'jamBuka', 'latitude', 'longitude', 'label', 'subkategori', 'foto']);
        });
    }
};
