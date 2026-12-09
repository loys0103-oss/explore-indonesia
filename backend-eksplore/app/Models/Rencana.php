<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

/**
 * Grup "Rencana Liburan Bersama".
 * Satu rencana punya anggota, usulan destinasi (+ suara), dan pengeluaran.
 */
class Rencana extends Model
{
    protected $table = 'rencana';

    // Tidak memakai created_at / updated_at; waktunya di kolom "dibuat".
    public $timestamps = false;

    protected $fillable = [
        'nama', 'tanggal_mulai', 'tanggal_selesai', 'kode_undangan', 'pembuat_id',
        'usulan_terpilih_id', 'ditetapkan',
    ];

    protected function casts(): array
    {
        return [
            'tanggal_mulai' => 'date:Y-m-d',
            'tanggal_selesai' => 'date:Y-m-d',
            'pembuat_id' => 'integer',
            'usulan_terpilih_id' => 'integer',
            'dibuat' => 'datetime',
            'ditetapkan' => 'datetime',
        ];
    }

    /** Usulan yang ditetapkan pembuat sebagai destinasi final (boleh kosong). */
    public function usulanTerpilih(): BelongsTo
    {
        return $this->belongsTo(UsulanDestinasi::class, 'usulan_terpilih_id');
    }

    /** Voting ditutup = sudah ada destinasi yang ditetapkan. */
    public function votingDitutup(): bool
    {
        return $this->usulan_terpilih_id !== null;
    }

    /**
     * Membuat kode undangan acak yang belum dipakai rencana lain,
     * mis. "K7P2QX9A". Huruf/angka yang mirip (0/O, 1/I) tidak dipakai
     * supaya mudah dibaca kalau kodenya diketik manual.
     */
    public static function buatKodeUndangan(): string
    {
        $huruf = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        do {
            $kode = '';
            for ($i = 0; $i < 8; $i++) {
                $kode .= $huruf[random_int(0, strlen($huruf) - 1)];
            }
        } while (static::where('kode_undangan', $kode)->exists());

        return $kode;
    }

    public function pembuat(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'pembuat_id');
    }

    public function anggota(): HasMany
    {
        return $this->hasMany(AnggotaRencana::class, 'rencana_id');
    }

    public function usulan(): HasMany
    {
        return $this->hasMany(UsulanDestinasi::class, 'rencana_id');
    }

    public function pengeluaran(): HasMany
    {
        return $this->hasMany(PengeluaranRencana::class, 'rencana_id');
    }

    /** Transfer antar-anggota yang sudah ditandai lunas. */
    public function pelunasan(): HasMany
    {
        return $this->hasMany(PelunasanRencana::class, 'rencana_id');
    }

    /** Apakah pengguna ini anggota grup? (dipakai untuk menjaga API) */
    public function punyaAnggota(int $penggunaId): bool
    {
        return $this->anggota()->where('pengguna_id', $penggunaId)->exists();
    }

    /**
     * Ambil rencana yang diikuti pengguna ini. Kalau rencananya tidak ada
     * ATAU pengguna bukan anggota, jawab 404 (orang luar tidak perlu tahu
     * grupnya ada). Dipakai semua controller Rencana Liburan Bersama.
     */
    public static function untukAnggota(int $id, int $penggunaId): self
    {
        $rencana = static::find($id);
        if (! $rencana || ! $rencana->punyaAnggota($penggunaId)) {
            abort(response()->json(['message' => 'Rencana tidak ditemukan.'], 404));
        }

        return $rencana;
    }

    /** Pastikan kode undangan selalu terisi saat rencana baru dibuat. */
    protected static function booted(): void
    {
        static::creating(function (Rencana $rencana) {
            if (blank($rencana->kode_undangan)) {
                $rencana->kode_undangan = static::buatKodeUndangan();
            }
        });
    }
}
