<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Destinasi extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak memakai "destinasis".
    protected $table = 'destinasi';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'nama', 'provinsi', 'kategori', 'harga', 'rating',
        'status', 'populer', 'deskripsi', 'alamat',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL:
    // harga & rating berupa angka, populer berupa true/false.
    protected function casts(): array
    {
        return [
            'harga' => 'integer',
            'rating' => 'float',
            'populer' => 'boolean',
        ];
    }
}
