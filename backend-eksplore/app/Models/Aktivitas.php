<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Aktivitas extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'aktivitas';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'nama', 'destinasi', 'harga', 'kuota', 'status', 'deskripsi',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL (harga & kuota berupa angka).
    protected function casts(): array
    {
        return [
            'harga' => 'integer',
            'kuota' => 'integer',
        ];
    }
}
