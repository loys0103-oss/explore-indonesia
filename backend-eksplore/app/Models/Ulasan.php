<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Ulasan extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'ulasan';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'nama', 'destinasi', 'rating', 'komentar', 'tanggal', 'status',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL.
    protected function casts(): array
    {
        return [
            'rating' => 'integer',
            'tanggal' => 'date:Y-m-d',
        ];
    }
}
