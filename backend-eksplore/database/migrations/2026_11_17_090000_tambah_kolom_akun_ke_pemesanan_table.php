<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Langkah 7 Bagian A: pemesanan dari aplikasi Flutter.
 *
 * Kolom lama (kode, nama, email, hp, destinasi, tglPesan, tglKunjung,
 * jumlah, total, metode, status) TIDAK diubah, jadi admin tetap jalan.
 * Kolom baru (semuanya boleh kosong, supaya 7 pesanan contoh tetap sah):
 *
 * - pengguna_id      : penghubung ke tabel pengguna (siapa pemesannya).
 *                      Kalau akun dihapus, pesanan TETAP ada (jadi kosong).
 * - tanggalKunjungan : tanggal kunjungan berbentuk tanggal asli
 *                      ('2026-11-20'). tglKunjung tetap teks untuk admin
 *                      ('20 November 2026').
 * - hargaSatuan      : harga per orang saat memesan (harga destinasi bisa
 *                      berubah nanti, pesanan lama tidak ikut berubah).
 * - kodePromo, diskon: kode promo yang dipakai & potongannya (rupiah).
 * - biayaAdmin       : biaya admin metode pembayaran (rupiah).
 *
 * total = hargaSatuan × jumlah − diskon + biayaAdmin  (dihitung server).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pemesanan', function (Blueprint $table) {
            $table->foreignId('pengguna_id')->nullable()->constrained('pengguna')->nullOnDelete();
            $table->date('tanggalKunjungan')->nullable();
            $table->unsignedBigInteger('hargaSatuan')->nullable();
            $table->string('kodePromo')->nullable();
            $table->unsignedBigInteger('diskon')->default(0);
            $table->unsignedBigInteger('biayaAdmin')->default(0);
        });
    }

    public function down(): void
    {
        Schema::table('pemesanan', function (Blueprint $table) {
            $table->dropConstrainedForeignId('pengguna_id');
            $table->dropColumn(['tanggalKunjungan', 'hargaSatuan', 'kodePromo', 'diskon', 'biayaAdmin']);
        });
    }
};
