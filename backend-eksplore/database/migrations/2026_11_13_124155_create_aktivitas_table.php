<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "aktivitas".
 * Nama kolom sama persis dengan DATA_AWAL.aktivitas di resources/admin/index.html.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('aktivitas', function (Blueprint $table) {
            $table->id();                                    // 1, 2, 3, ...
            $table->string('nama');                          // 'Snorkeling Pasir Timbul'
            $table->string('destinasi');                     // NAMA destinasi, mis. 'Kepulauan Raja Ampat'
            $table->unsignedBigInteger('harga')->default(0); // 450000 (0 = gratis)
            $table->unsignedInteger('kuota')->default(0);    // 20 (orang per hari)
            $table->string('status')->default('Aktif');      // 'Aktif' / 'Nonaktif'
            $table->text('deskripsi')->nullable();           // boleh kosong
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('aktivitas');
    }
};
