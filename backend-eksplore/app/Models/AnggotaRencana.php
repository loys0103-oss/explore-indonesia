<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Anggota sebuah Rencana Liburan Bersama.
 * Peran: "Pembuat" (yang membuat grup) atau "Anggota" (yang diundang).
 */
class AnggotaRencana extends Model
{
    protected $table = 'anggota_rencana';

    public $timestamps = false;

    protected $fillable = ['rencana_id', 'pengguna_id', 'peran'];

    protected function casts(): array
    {
        return [
            'rencana_id' => 'integer',
            'pengguna_id' => 'integer',
            'bergabung' => 'datetime',
        ];
    }

    public function rencana(): BelongsTo
    {
        return $this->belongsTo(Rencana::class, 'rencana_id');
    }

    public function pengguna(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'pengguna_id');
    }
}
