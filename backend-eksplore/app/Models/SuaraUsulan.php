<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Satu suara (vote): pengguna X memilih usulan destinasi Y.
 */
class SuaraUsulan extends Model
{
    protected $table = 'suara_usulan';

    public $timestamps = false;

    protected $fillable = ['usulan_id', 'pengguna_id'];

    protected function casts(): array
    {
        return [
            'usulan_id' => 'integer',
            'pengguna_id' => 'integer',
            'dibuat' => 'datetime',
        ];
    }

    public function usulan(): BelongsTo
    {
        return $this->belongsTo(UsulanDestinasi::class, 'usulan_id');
    }

    public function pengguna(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'pengguna_id');
    }
}
