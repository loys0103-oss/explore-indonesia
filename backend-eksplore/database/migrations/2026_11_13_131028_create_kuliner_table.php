<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "kuliner".
 * Nama kolom sama persis dengan DATA_AWAL.kuliner di resources/admin/index.html,
 * termasuk huruf besar di "hargaRata" dan "jamBuka".
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('kuliner', function (Blueprint $table) {
            $table->id();                                        // 1, 2, 3, ...
            $table->string('nama');                              // 'Warung Tengger Asli'
            $table->string('destinasi');                         // NAMA destinasi terdekat
            $table->string('jenis')->nullable();                 // 'Masakan Tradisional'
            $table->unsignedBigInteger('hargaRata')->default(0); // 35000
            $table->string('jamBuka')->nullable();               // '06.00 - 20.00'
            $table->decimal('rating', 2, 1)->default(0);         // 4.6 (0.0 – 5.0)
            $table->string('status')->default('Aktif');          // 'Aktif' / 'Nonaktif'
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('kuliner');
    }
};
