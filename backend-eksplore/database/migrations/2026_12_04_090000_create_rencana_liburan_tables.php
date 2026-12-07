<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Fitur "Rencana Liburan Bersama" — Langkah 1: tabel database.
 *
 * Satu grup perjalanan disebut "rencana". Isinya:
 *
 *   rencana              grup perjalanan (nama, tanggal, kode undangan)
 *   ├─ anggota_rencana   siapa saja yang ikut di grup
 *   ├─ usulan_destinasi  destinasi yang diusulkan anggota
 *   │   └─ suara_usulan  siapa memilih usulan mana (voting)
 *   └─ pengeluaran_rencana  biaya bersama + siapa yang sudah membayar
 *
 * Sama seperti tabel favorit, semuanya terhubung lewat id (bukan nama),
 * dan ikut terhapus otomatis kalau rencananya dihapus (cascadeOnDelete).
 * Tabel-tabel ini belum ada di halaman admin (bukan bagian DATA_AWAL).
 */
return new class extends Migration
{
    public function up(): void
    {
        // Grup perjalanan.
        Schema::create('rencana', function (Blueprint $table) {
            $table->id();
            $table->string('nama');                                // mis. "Liburan ke Bali"
            $table->date('tanggal_mulai')->nullable();             // boleh diisi belakangan
            $table->date('tanggal_selesai')->nullable();
            // Kode acak untuk tautan undangan, mis. .../gabung/K7P2QX9A
            $table->string('kode_undangan', 16)->unique();
            $table->foreignId('pembuat_id')->constrained('pengguna')->cascadeOnDelete();
            $table->timestamp('dibuat')->useCurrent();
        });

        // Anggota grup. Pembuat rencana juga tercatat di sini (peran "Pembuat").
        Schema::create('anggota_rencana', function (Blueprint $table) {
            $table->id();
            $table->foreignId('rencana_id')->constrained('rencana')->cascadeOnDelete();
            $table->foreignId('pengguna_id')->constrained('pengguna')->cascadeOnDelete();
            $table->string('peran')->default('Anggota');           // "Pembuat" atau "Anggota"
            $table->timestamp('bergabung')->useCurrent();

            // Satu orang tidak bisa bergabung dua kali ke grup yang sama.
            $table->unique(['rencana_id', 'pengguna_id']);
        });

        // Destinasi yang diusulkan anggota untuk dipilih bersama.
        Schema::create('usulan_destinasi', function (Blueprint $table) {
            $table->id();
            $table->foreignId('rencana_id')->constrained('rencana')->cascadeOnDelete();
            $table->foreignId('destinasi_id')->constrained('destinasi')->cascadeOnDelete();
            $table->foreignId('pengusul_id')->constrained('pengguna')->cascadeOnDelete();
            $table->string('catatan')->nullable();                 // alasan singkat mengusulkan
            $table->timestamp('dibuat')->useCurrent();

            // Destinasi yang sama tidak bisa diusulkan dua kali di satu grup.
            $table->unique(['rencana_id', 'destinasi_id']);
        });

        // Suara (voting): satu baris = pengguna X memilih usulan Y.
        Schema::create('suara_usulan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('usulan_id')->constrained('usulan_destinasi')->cascadeOnDelete();
            $table->foreignId('pengguna_id')->constrained('pengguna')->cascadeOnDelete();
            $table->timestamp('dibuat')->useCurrent();

            // Satu orang hanya bisa memberi satu suara per usulan.
            $table->unique(['usulan_id', 'pengguna_id']);
        });

        // Pengeluaran bersama. Biaya dibagi rata ke semua anggota grup;
        // "pembayar" = anggota yang sudah menalangi biaya ini.
        Schema::create('pengeluaran_rencana', function (Blueprint $table) {
            $table->id();
            $table->foreignId('rencana_id')->constrained('rencana')->cascadeOnDelete();
            $table->string('judul');                               // mis. "Sewa mobil"
            $table->string('kategori')->default('Lainnya');        // Transportasi, Penginapan, Makan, Tiket, Lainnya
            $table->unsignedBigInteger('jumlah');                  // dalam rupiah, tanpa desimal
            $table->foreignId('pembayar_id')->constrained('pengguna')->cascadeOnDelete();
            $table->date('tanggal')->nullable();
            $table->timestamp('dibuat')->useCurrent();
        });
    }

    public function down(): void
    {
        // Dihapus dari yang paling "anak" dulu, supaya foreign key tidak menghalangi.
        Schema::dropIfExists('pengeluaran_rencana');
        Schema::dropIfExists('suara_usulan');
        Schema::dropIfExists('usulan_destinasi');
        Schema::dropIfExists('anggota_rencana');
        Schema::dropIfExists('rencana');
    }
};
