<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "ulasan".
 * Nama kolom sama persis dengan DATA_AWAL.ulasan di resources/admin/index.html.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('ulasan', function (Blueprint $table) {
            $table->id();                                   // 1, 2, 3, ...
            $table->string('nama');                         // nama wisatawan
            $table->string('destinasi');                    // NAMA destinasi
            $table->unsignedTinyInteger('rating');          // 1 – 5 bintang
            $table->text('komentar')->nullable();           // isi ulasan
            $table->date('tanggal')->useCurrent();          // '2025-06-07' (otomatis hari ini)
            $table->string('status')->default('Tampil');    // 'Tampil' / 'Disembunyikan'
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ulasan');
    }
};
