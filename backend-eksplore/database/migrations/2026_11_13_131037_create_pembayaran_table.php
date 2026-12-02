<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Membuat tabel "pembayaran" (metode pembayaran).
 * Nama kolom sama persis dengan DATA_AWAL.pembayaran di resources/admin/index.html.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pembayaran', function (Blueprint $table) {
            $table->id();                                         // 1, 2, 3, ...
            $table->string('nama');                               // 'BCA Virtual Account'
            $table->string('jenis')->default('Virtual Account');  // 'Virtual Account' / 'E-Wallet' / 'QR Code' / 'Kartu Kredit'
            $table->unsignedInteger('biaya')->default(0);         // 4000 (biaya admin, 0 = gratis)
            $table->boolean('aktif')->default(false);             // saklar "Tampil di Aplikasi"
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pembayaran');
    }
};
