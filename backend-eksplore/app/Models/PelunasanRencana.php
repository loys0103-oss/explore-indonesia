<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Catatan "sudah lunas": [dari] sudah mentransfer [jumlah] ke [ke]
 * untuk melunasi pembagian biaya sebuah Rencana.
 */
class PelunasanRencana extends Model
{
    protected $table = 'pelunasan_rencana';

    public $timestamps = false;

    protected $fillable = ['rencana_id', 'dari_id', 'ke_id', 'jumlah', 'dicatat_oleh_id'];

    protected function casts(): array
    {
        return [
            'rencana_id' => 'integer',
            'dari_id' => 'integer',
            'ke_id' => 'integer',
            'jumlah' => 'integer',
            'dicatat_oleh_id' => 'integer',
            'dibuat' => 'datetime',
        ];
    }

    public function dari(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'dari_id');
    }

    public function ke(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'ke_id');
    }

    public function pencatat(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'dicatat_oleh_id');
    }
}
