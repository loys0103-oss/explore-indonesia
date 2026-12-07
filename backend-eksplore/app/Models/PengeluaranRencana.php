<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Pengeluaran bersama di sebuah Rencana (mis. transportasi, penginapan).
 * "pembayar" = anggota yang sudah membayar/menalangi biaya ini.
 * Biayanya nanti dibagi rata ke semua anggota grup.
 */
class PengeluaranRencana extends Model
{
    protected $table = 'pengeluaran_rencana';

    public $timestamps = false;

    /** Pilihan kategori yang boleh dipakai. */
    public const KATEGORI = ['Transportasi', 'Penginapan', 'Makan', 'Tiket', 'Lainnya'];

    protected $fillable = [
        'rencana_id', 'judul', 'kategori', 'jumlah', 'pembayar_id', 'tanggal',
    ];

    protected function casts(): array
    {
        return [
            'rencana_id' => 'integer',
            'jumlah' => 'integer',
            'pembayar_id' => 'integer',
            'tanggal' => 'date:Y-m-d',
            'dibuat' => 'datetime',
        ];
    }

    public function rencana(): BelongsTo
    {
        return $this->belongsTo(Rencana::class, 'rencana_id');
    }

    public function pembayar(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'pembayar_id');
    }
}
