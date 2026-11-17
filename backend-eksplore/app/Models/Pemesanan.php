<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Pemesanan extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'pemesanan';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    // (Admin hanya bisa mengubah kolom yang ada di PemesananController::aturan.)
    protected $fillable = [
        'kode', 'nama', 'email', 'hp', 'destinasi', 'tglPesan', 'tglKunjung',
        'jumlah', 'total', 'metode', 'status',
        // Langkah 7: pesanan dari aplikasi Flutter
        'pengguna_id', 'tanggalKunjungan', 'hargaSatuan', 'kodePromo', 'diskon', 'biayaAdmin',
    ];

    protected function casts(): array
    {
        return [
            'jumlah' => 'integer',
            'total' => 'integer',
            'tglPesan' => 'date:Y-m-d',
            'pengguna_id' => 'integer',
            'tanggalKunjungan' => 'date:Y-m-d',
            'hargaSatuan' => 'integer',
            'diskon' => 'integer',
            'biayaAdmin' => 'integer',
        ];
    }
}
