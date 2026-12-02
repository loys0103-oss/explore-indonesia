<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "promo".
 * Nama kolom sama persis dengan DATA_AWAL.promo di resources/admin/index.html.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('promo', function (Blueprint $table) {
            $table->id();                                      // 1, 2, 3, ...
            $table->string('kode')->unique();                  // 'NUSANTARA30' (tidak boleh kembar)
            $table->unsignedTinyInteger('diskon')->default(0); // 30 (persen, 0 – 100)
            $table->string('untuk')->nullable();               // 'Semua destinasi'
            $table->date('berlaku')->nullable();               // '2025-07-31' (berlaku sampai)
            $table->unsignedInteger('kuota')->default(0);      // 200 (batas pemakaian)
            $table->unsignedInteger('terpakai')->default(0);   // 84 (sudah dipakai)
            $table->boolean('aktif')->default(true);           // saklar "Aktif"
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('promo');
    }
};
