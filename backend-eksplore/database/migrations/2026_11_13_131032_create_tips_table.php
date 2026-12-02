<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "tips".
 * Nama kolom sama persis dengan DATA_AWAL.tips di resources/admin/index.html.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tips', function (Blueprint $table) {
            $table->id();                                         // 1, 2, 3, ...
            $table->string('judul');                              // 'Persiapan Melihat Sunrise di Bromo'
            $table->string('kategori')->default('Tips Perjalanan'); // 'Tips Perjalanan' / 'Ramah Lingkungan' / 'Budaya' / 'Kuliner'
            $table->text('ringkasan')->nullable();                // isi singkat artikel
            $table->string('status')->default('Draf');            // 'Terbit' / 'Draf'
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tips');
    }
};
