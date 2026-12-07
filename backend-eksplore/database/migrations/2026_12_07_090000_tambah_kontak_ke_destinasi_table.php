<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Menambah kolom "kontak" (kontak pengelola destinasi) ke tabel "destinasi".
 * Dipakai fitur Mode Perjalanan Offline di aplikasi Flutter.
 * Boleh kosong, supaya destinasi lama tetap sah. Diisi Admin lewat form destinasi.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('destinasi', function (Blueprint $table) {
            $table->string('kontak')->nullable();   // mis. '+62 812-3456-7890 (Balai TN Bromo)'
        });
    }

    public function down(): void
    {
        Schema::table('destinasi', function (Blueprint $table) {
            $table->dropColumn('kontak');
        });
    }
};
