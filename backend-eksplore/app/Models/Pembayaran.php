<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Pembayaran extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'pembayaran';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'nama', 'jenis', 'biaya', 'aktif',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL:
    // biaya berupa angka, aktif berupa true/false.
    protected function casts(): array
    {
        return [
            'biaya' => 'integer',
            'aktif' => 'boolean',
        ];
    }
}
