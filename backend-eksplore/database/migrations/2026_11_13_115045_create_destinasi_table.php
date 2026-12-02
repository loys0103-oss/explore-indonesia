<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "destinasi".
 * Nama kolom sama persis dengan DATA_AWAL.destinasi di resources/admin/index.html.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('destinasi', function (Blueprint $table) {
            $table->id();                                   // 1, 2, 3, ...
            $table->string('nama');                         // 'Kepulauan Raja Ampat'
            $table->string('provinsi');                     // 'Papua Barat'
            $table->string('kategori')->default('Alam');    // 'Alam' / 'Pantai' / 'Kuliner'
            $table->unsignedBigInteger('harga')->default(0); // 1125000 (rupiah, tanpa titik)
            $table->decimal('rating', 2, 1)->default(0);    // 4.8 (0.0 – 5.0)
            $table->string('status')->default('Aktif');     // 'Aktif' / 'Draf' / 'Nonaktif'
            $table->boolean('populer')->default(false);     // true / false
            $table->text('deskripsi')->nullable();          // boleh kosong
            $table->string('alamat')->nullable();           // boleh kosong
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('destinasi');
    }
};
