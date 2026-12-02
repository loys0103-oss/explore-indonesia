<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Admin;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * Login Admin Utama untuk halaman resources/admin/index.html (Tahap 7).
 *
 * Cara kerjanya sama dengan login wisatawan (AkunController):
 * login berhasil -> server memberi token -> halaman admin mengirim token itu
 * di setiap permintaan lewat header "Authorization: Bearer <token>".
 *
 * Bedanya: token admin hanya berlaku 12 jam, lalu admin harus masuk lagi.
 */
class AdminAuthController extends Controller
{
    /** Lama token admin berlaku (jam). */
    public const MASA_BERLAKU_JAM = 12;

    /**
     * POST /api/admin/masuk   (dibatasi 5 kali per menit)
     * Isi: email, password.
     */
    public function masuk(Request $request)
    {
        $data = $request->validate([
            'email' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'max:72'],
        ], [
            'email.required' => 'Email wajib diisi.',
            'password.required' => 'Kata sandi wajib diisi.',
        ]);

        $admin = Admin::whereRaw('lower(email) = ?', [mb_strtolower(trim($data['email']))])->first();

        // Pesan sengaja sama untuk "email tidak ada" dan "sandi salah".
        if (! $admin || ! Hash::check($data['password'], $admin->password)) {
            throw ValidationException::withMessages([
                'email' => 'Email atau kata sandi salah.',
            ]);
        }

        // Token lama yang sudah kedaluwarsa dibersihkan dulu.
        $admin->tokens()->where('expires_at', '<', now())->delete();

        $token = $admin->createToken(
            'admin-web',
            ['admin'],
            now()->addHours(self::MASA_BERLAKU_JAM),
        )->plainTextToken;

        return response()->json([
            'token' => $token,
            'admin' => $admin->only(['id', 'nama', 'email']),
        ]);
    }

    /**
     * GET /api/admin/profil   (butuh token admin)
     * Dipakai halaman admin untuk memeriksa apakah token masih berlaku.
     */
    public function profil(Request $request)
    {
        return $request->user()->only(['id', 'nama', 'email']);
    }

    /**
     * POST /api/admin/keluar   (butuh token admin)
     * Menghapus token yang sedang dipakai.
     */
    public function keluar(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['pesan' => 'Berhasil keluar.']);
    }
}
