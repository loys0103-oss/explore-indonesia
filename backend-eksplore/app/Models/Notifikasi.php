<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Notifikasi extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'notifikasi';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'judul', 'pesan', 'tujuan', 'tanggal',
    ];

    // Tanggal dikirim berbentuk '2025-07-03', sama seperti DATA_AWAL.
    protected function casts(): array
    {
        return [
            'tanggal' => 'date:Y-m-d',
        ];
    }
}
