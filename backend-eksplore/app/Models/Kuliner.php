<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Kuliner extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'kuliner';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'nama', 'destinasi', 'jenis', 'hargaRata', 'jamBuka', 'rating', 'status',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL (angka, bukan teks).
    protected function casts(): array
    {
        return [
            'hargaRata' => 'integer',
            'rating' => 'float',
        ];
    }
}
