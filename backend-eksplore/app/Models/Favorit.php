<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * Destinasi favorit milik seorang pengguna (Langkah 6).
 */
class Favorit extends Model
{
    protected $table = 'favorit';

    // Tidak memakai created_at / updated_at; waktunya di kolom "dibuat".
    public $timestamps = false;

    protected $fillable = ['pengguna_id', 'destinasi_id'];

    protected function casts(): array
    {
        return [
            'pengguna_id' => 'integer',
            'destinasi_id' => 'integer',
            'dibuat' => 'datetime',
        ];
    }
}
