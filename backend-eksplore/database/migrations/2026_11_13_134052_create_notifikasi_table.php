<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "notifikasi".
 * Nama kolom sama persis dengan DATA_AWAL.notifikasi di resources/admin/index.html.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('notifikasi', function (Blueprint $table) {
            $table->id();                                         // 1, 2, 3, ...
            $table->string('judul');                              // 'Pesanan dikonfirmasi'
            $table->text('pesan');                                // isi pesan
            $table->string('tujuan')->default('Semua pengguna');  // 'Semua pengguna' / 'Pengguna tertentu'
            $table->date('tanggal')->useCurrent();                // '2025-07-03' (otomatis hari ini)
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notifikasi');
    }
};
