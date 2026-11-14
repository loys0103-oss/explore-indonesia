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
    protected $fillable = [
        'kode', 'nama', 'email', 'hp', 'destinasi', 'tglPesan', 'tglKunjung',
        'jumlah', 'total', 'metode', 'status',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL:
    // angka tetap angka, tglPesan berbentuk '2025-07-02'.
    protected function casts(): array
    {
        return [
            'jumlah' => 'integer',
            'total' => 'integer',
            'tglPesan' => 'date:Y-m-d',
        ];
    }
}
