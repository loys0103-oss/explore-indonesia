<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Pengguna extends Model
{
    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'pengguna';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    protected $fillable = [
        'nama', 'email', 'hp', 'bergabung', 'status',
    ];

    // Tanggal dikirim berbentuk '2025-03-14', sama seperti DATA_AWAL.
    protected function casts(): array
    {
        return [
            'bergabung' => 'date:Y-m-d',
        ];
    }
}
