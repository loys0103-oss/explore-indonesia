<?php

namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Wisatawan pengguna aplikasi Flutter.
 *
 * Memakai "Authenticatable" + "HasApiTokens" supaya pengguna ini bisa
 * login dan mendapat token Sanctum (lihat AkunController).
 */
class Pengguna extends Authenticatable
{
    use HasApiTokens;

    // Nama tabel ditulis manual, supaya Laravel tidak menebak nama lain.
    protected $table = 'pengguna';

    // Tabel ini tidak punya kolom created_at / updated_at (mengikuti DATA_AWAL).
    public $timestamps = false;

    // Kolom yang boleh diisi dari form admin / aplikasi.
    // (Form admin tidak bisa mengubah password: PenggunaController tidak
    // menerima isian "password".)
    protected $fillable = [
        'nama', 'email', 'hp', 'bergabung', 'status', 'password',
    ];

    // Hash password TIDAK PERNAH ikut dikirim di jawaban API
    // (GET /api/pengguna, /api/admin/semua, /api/akun/profil, ...).
    protected $hidden = [
        'password',
    ];

    protected function casts(): array
    {
        return [
            // Tanggal dikirim berbentuk '2025-03-14', sama seperti DATA_AWAL.
            'bergabung' => 'date:Y-m-d',
            // Kata sandi otomatis di-hash (bcrypt) saat disimpan.
            'password' => 'hashed',
        ];
    }

    /**
     * Nomor HP dalam bentuk seragam, supaya '+62 812-3456-7890',
     * '6281234567890', dan '081234567890' dianggap nomor yang sama.
     */
    public static function rapikanHp(?string $hp): string
    {
        $angka = preg_replace('/\D/', '', $hp ?? '');

        return preg_replace('/^62/', '0', $angka);
    }

    /**
     * Cari pengguna lain yang memakai nomor HP yang sama (setelah dirapikan).
     * Pencarian dilakukan di database (PostgreSQL regexp_replace).
     */
    public static function denganHp(string $hp)
    {
        return static::query()->whereRaw(
            "regexp_replace(regexp_replace(coalesce(hp, ''), '[^0-9]', '', 'g'), '^62', '0') = ?",
            [static::rapikanHp($hp)],
        );
    }
}
