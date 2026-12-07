<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Destinasi yang diusulkan seorang anggota di sebuah Rencana.
 * Anggota lain memberi suara lewat tabel suara_usulan.
 */
class UsulanDestinasi extends Model
{
    protected $table = 'usulan_destinasi';

    public $timestamps = false;

    protected $fillable = ['rencana_id', 'destinasi_id', 'pengusul_id', 'catatan'];

    protected function casts(): array
    {
        return [
            'rencana_id' => 'integer',
            'destinasi_id' => 'integer',
            'pengusul_id' => 'integer',
            'dibuat' => 'datetime',
        ];
    }

    public function rencana(): BelongsTo
    {
        return $this->belongsTo(Rencana::class, 'rencana_id');
    }

    public function destinasi(): BelongsTo
    {
        return $this->belongsTo(Destinasi::class, 'destinasi_id');
    }

    public function pengusul(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'pengusul_id');
    }

    public function suara(): HasMany
    {
        return $this->hasMany(SuaraUsulan::class, 'usulan_id');
    }
}
