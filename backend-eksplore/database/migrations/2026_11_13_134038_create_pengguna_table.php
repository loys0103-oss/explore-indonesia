<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "pengguna" (wisatawan pengguna aplikasi).
 * Nama kolom sama persis dengan DATA_AWAL.pengguna di resources/admin/index.html.
 * Belum ada kolom password: login wisatawan dibuat nanti di tahap Flutter.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pengguna', function (Blueprint $table) {
            $table->id();                                        // 1, 2, 3, ...
            $table->string('nama');                              // 'Sarah Amanda'
            $table->string('email')->unique();                   // tidak boleh kembar
            $table->string('hp')->nullable();                    // '+62 812-3456-7890'
            $table->date('bergabung')->useCurrent();             // '2025-03-14' (otomatis hari ini)
            $table->string('status')->default('Aktif');          // 'Aktif' / 'Diblokir'
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pengguna');
    }
};
