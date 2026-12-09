<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Rencana Liburan Bersama — tambahan "Tandai Lunas".
 *
 * Satu baris = catatan bahwa [dari] SUDAH mentransfer [jumlah] ke [ke]
 * untuk melunasi pembagian biaya grup. Transfer ini ikut dihitung di
 * App\Support\PembagianBiaya, jadi daftar "siapa bayar ke siapa" otomatis
 * berkurang setelah ditandai lunas.
 *
 *   rencana
 *   └─ pelunasan_rencana   transfer antar-anggota yang sudah dilakukan
 *
 * Ikut terhapus otomatis kalau rencananya dihapus (cascadeOnDelete).
 * Tabel ini belum ada di halaman admin (bukan bagian DATA_AWAL).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('pelunasan_rencana', function (Blueprint $table) {
            $table->id();
            $table->foreignId('rencana_id')->constrained('rencana')->cascadeOnDelete();
            $table->foreignId('dari_id')->constrained('pengguna')->cascadeOnDelete();     // yang mentransfer
            $table->foreignId('ke_id')->constrained('pengguna')->cascadeOnDelete();       // yang menerima
            $table->unsignedBigInteger('jumlah');                                         // rupiah, tanpa desimal
            $table->foreignId('dicatat_oleh_id')->constrained('pengguna')->cascadeOnDelete(); // siapa yang menekan "Tandai Lunas"
            $table->timestamp('dibuat')->useCurrent();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pelunasan_rencana');
    }
};
