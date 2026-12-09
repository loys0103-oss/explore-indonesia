<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Rencana Liburan Bersama — tambahan "Tetapkan Destinasi".
 *
 * Pembuat rencana bisa menetapkan satu usulan sebagai destinasi FINAL.
 * Selama usulan_terpilih_id terisi, voting dianggap DITUTUP:
 * tidak bisa memberi suara, mengusulkan, atau menghapus usulan,
 * sampai pembuat rencana membuka voting lagi (kolom dikosongkan).
 *
 * Kalau usulannya terhapus, kolom ini otomatis kosong lagi (nullOnDelete).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('rencana', function (Blueprint $table) {
            $table->foreignId('usulan_terpilih_id')->nullable()
                ->constrained('usulan_destinasi')->nullOnDelete();
            $table->timestamp('ditetapkan')->nullable();      // kapan destinasi ditetapkan
        });
    }

    public function down(): void
    {
        Schema::table('rencana', function (Blueprint $table) {
            $table->dropConstrainedForeignId('usulan_terpilih_id');
            $table->dropColumn('ditetapkan');
        });
    }
};
