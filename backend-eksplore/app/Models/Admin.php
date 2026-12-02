<?php

namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Akun Admin Utama (halaman resources/admin/index.html).
 *
 * Login lewat POST /api/admin/masuk dan mendapat token Sanctum, sama seperti
 * wisatawan. Bedanya: middleware "admin" hanya menerima token milik model
 * INI, jadi token wisatawan (model Pengguna) ditolak di API admin.
 */
class Admin extends Authenticatable
{
    use HasApiTokens;

    protected $table = 'admin';

    protected $fillable = ['nama', 'email', 'password'];

    // Hash kata sandi tidak pernah ikut dikirim di jawaban API.
    protected $hidden = ['password'];

    protected function casts(): array
    {
        return [
            // Kata sandi otomatis di-hash saat disimpan.
            'password' => 'hashed',
        ];
    }
}
