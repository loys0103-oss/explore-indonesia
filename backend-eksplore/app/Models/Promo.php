<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Promo extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'promo';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'kode', 'diskon', 'untuk', 'berlaku', 'kuota', 'terpakai', 'aktif',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL:
    // angka tetap angka, aktif berupa true/false, tanggal berbentuk '2025-07-31'.
    protected function casts(): array
    {
        return [
            'diskon' => 'integer',
            'kuota' => 'integer',
            'terpakai' => 'integer',
            'aktif' => 'boolean',
            'berlaku' => 'date:Y-m-d',
        ];
    }
}
