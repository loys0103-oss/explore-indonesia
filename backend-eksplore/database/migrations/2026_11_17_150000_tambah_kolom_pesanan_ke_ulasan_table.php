<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Langkah 7 Bagian C: ulasan dari aplikasi Flutter.
 *
 * Kolom lama (nama, destinasi, rating, komentar, tanggal, status) tidak
 * diubah, jadi menu Ulasan di admin tetap jalan. Kolom baru (boleh kosong,
 * supaya ulasan contoh tetap sah):
 *
 * - pengguna_id  : siapa penulisnya (akun).
 * - pemesanan_id : pesanan yang diulas. UNIK: satu pesanan hanya boleh
 *                  diulas satu kali.
 * Kalau akun/pesanan dihapus, ulasannya TETAP ada (kolomnya jadi kosong).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('ulasan', function (Blueprint $table) {
            $table->foreignId('pengguna_id')->nullable()->constrained('pengguna')->nullOnDelete();
            $table->foreignId('pemesanan_id')->nullable()->unique()->constrained('pemesanan')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('ulasan', function (Blueprint $table) {
            $table->dropConstrainedForeignId('pemesanan_id');
            $table->dropConstrainedForeignId('pengguna_id');
        });
    }
};
