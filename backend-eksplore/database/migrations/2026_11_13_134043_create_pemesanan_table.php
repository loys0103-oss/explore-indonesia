<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "pemesanan" (pesanan tiket).
 * Nama kolom sama persis dengan DATA_AWAL.pemesanan di resources/admin/index.html,
 * termasuk huruf besar di "tglPesan" dan "tglKunjung".
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pemesanan', function (Blueprint $table) {
            $table->id();                                              // 1, 2, 3, ...
            $table->string('kode')->unique();                          // '#EXP-2025-0517' (tidak boleh kembar)
            $table->string('nama');                                    // nama wisatawan
            $table->string('email');                                   // email wisatawan
            $table->string('hp')->nullable();                          // no. WhatsApp
            $table->string('destinasi');                               // NAMA destinasi
            $table->date('tglPesan')->useCurrent();                    // '2025-07-02' (tanggal booking)
            $table->string('tglKunjung');                              // '20 Juli 2025' (teks bebas, bisa rentang)
            $table->unsignedInteger('jumlah')->default(1);             // jumlah pengunjung
            $table->unsignedBigInteger('total')->default(0);           // 3325000 (rupiah)
            $table->string('metode')->nullable();                      // 'BCA Virtual Account'
            $table->string('status')->default('Menunggu Pembayaran'); // lihat daftar status di controller
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pemesanan');
    }
};
