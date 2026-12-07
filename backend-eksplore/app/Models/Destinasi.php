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
        // Kolom tambahan untuk aplikasi Flutter:
        'ringkasan', 'jamBuka', 'latitude', 'longitude', 'label', 'subkategori', 'foto',
        // Kontak pengelola (Mode Perjalanan Offline):
        'kontak',
    ];

    // Supaya JSON yang dikirim bentuknya sama dengan DATA_AWAL:
    // harga & rating berupa angka, populer berupa true/false,
    // latitude/longitude berupa angka, label berupa daftar ["...", "..."].
    protected function casts(): array
    {
        return [
            'harga' => 'integer',
            'rating' => 'float',
            'populer' => 'boolean',
            'latitude' => 'float',
            'longitude' => 'float',
            'label' => 'array',
            // Bukan kolom tabel: dihitung dari tabel ulasan di GET /api/destinasi.
            'jumlahUlasan' => 'integer',
        ];
    }
}
