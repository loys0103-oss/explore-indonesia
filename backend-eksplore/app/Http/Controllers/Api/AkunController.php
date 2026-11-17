<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pengguna;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

/**
 * Akun wisatawan untuk aplikasi Flutter (Langkah 5):
 * daftar, masuk (login), lihat & ubah profil, keluar.
 *
 * Cara kerja token (Laravel Sanctum):
 * 1. Saat login berhasil, server membuat token acak dan mengirimnya ke Flutter.
 * 2. Flutter menyimpan token itu, lalu mengirimnya di setiap permintaan
 *    berikutnya lewat header:  Authorization: Bearer <token>
 * 3. Saat keluar, token itu dihapus dari server sehingga tidak berlaku lagi.
 */
class AkunController extends Controller
{
    /** Pesan-pesan pemeriksaan isian dalam bahasa Indonesia. */
    private const PESAN = [
        'nama.required' => 'Nama lengkap wajib diisi.',
        'nama.min' => 'Nama lengkap minimal 3 huruf.',
        'email.required' => 'Email wajib diisi.',
        'email.email' => 'Format email belum benar.',
        'email.unique' => 'Email ini sudah terdaftar. Silakan masuk.',
        'hp.required' => 'Nomor telepon wajib diisi.',
        'password.required' => 'Kata sandi wajib diisi.',
        'password.min' => 'Kata sandi minimal 8 karakter.',
        'password.max' => 'Kata sandi maksimal 72 karakter.',
        'identitas.required' => 'Email atau nomor telepon wajib diisi.',
    ];

    /**
     * Aturan nomor HP Indonesia: 08..., 628..., atau +628..., boleh memakai
     * spasi/tanda hubung (contoh '+62 812-3456-7890'). Sama dengan
     * Validator.telepon di Flutter.
     */
    public static function aturanHp(): array
    {
        return ['required', 'string', 'max:30', function (string $kolom, mixed $nilai, \Closure $gagal) {
            $rapi = preg_replace('/[\s\-]/', '', (string) $nilai);
            if (! preg_match('/^(\+62|62|0)8\d{8,11}$/', $rapi)) {
                $gagal('Nomor telepon belum benar, contoh: 081234567890.');
            }
        }];
    }

    /**
     * POST /api/akun/daftar
     * Isi: nama, email, hp, password. Pengguna baru langsung muncul di menu
     * Pengguna di admin (status Aktif, tanggal bergabung = hari ini).
     * Setelah daftar, pengguna diminta login (tidak langsung diberi token).
     */
    public function daftar(Request $request)
    {
        // Email disimpan huruf kecil supaya "Budi@Email.com" = "budi@email.com".
        $request->merge(['email' => mb_strtolower(trim((string) $request->input('email')))]);

        $data = $request->validate([
            'nama' => ['required', 'string', 'min:3', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:pengguna,email'],
            'hp' => self::aturanHp(),
            'password' => ['required', 'string', 'min:8', 'max:72'],
        ], self::PESAN);

        if (Pengguna::denganHp($data['hp'])->exists()) {
            throw ValidationException::withMessages([
                'hp' => 'Nomor telepon ini sudah terdaftar.',
            ]);
        }

        $pengguna = Pengguna::create([
            'nama' => trim($data['nama']),
            'email' => $data['email'],
            'hp' => trim($data['hp']),
            'password' => $data['password'], // di-hash otomatis (lihat model)
            'bergabung' => now()->toDateString(),
            'status' => 'Aktif',
        ]);

        return response()->json([
            'pesan' => 'Akun berhasil dibuat. Silakan masuk.',
            'pengguna' => $pengguna->fresh(),
        ], 201);
    }

    /**
     * POST /api/akun/masuk
     * Isi: identitas (email ATAU nomor telepon), password.
     * Jawaban: { token, pengguna }.
     */
    public function masuk(Request $request)
    {
        $data = $request->validate([
            'identitas' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'max:72'],
        ], self::PESAN);

        $identitas = trim($data['identitas']);
        if (str_contains($identitas, '@')) {
            $pengguna = Pengguna::whereRaw('lower(email) = ?', [mb_strtolower($identitas)])->first();
        } else {
            // Nomor telepon hanya dipakai kalau tepat SATU akun yang memakainya.
            $calon = Pengguna::denganHp($identitas)->limit(2)->get();
            $pengguna = $calon->count() === 1 ? $calon->first() : null;
        }

        // Pesan sengaja sama untuk "akun tidak ada" dan "sandi salah",
        // supaya orang lain tidak bisa menebak email mana yang terdaftar.
        if (! $pengguna || ! $pengguna->password || ! Hash::check($data['password'], $pengguna->password)) {
            throw ValidationException::withMessages([
                'identitas' => 'Email/nomor telepon atau kata sandi salah. Silakan periksa kembali.',
            ]);
        }

        // Status dicek SETELAH kata sandi benar (lihat alasan di atas).
        if ($pengguna->status === 'Diblokir') {
            return $this->jawabDiblokir();
        }

        $token = $pengguna->createToken('flutter')->plainTextToken;

        return response()->json([
            'token' => $token,
            'pengguna' => $pengguna,
        ]);
    }

    /**
     * GET /api/akun/profil   (butuh token)
     * Data pengguna pemilik token.
     */
    public function profil(Request $request)
    {
        $pengguna = $request->user();
        if ($pengguna->status === 'Diblokir') {
            $pengguna->currentAccessToken()->delete();

            return $this->jawabDiblokir();
        }

        return $pengguna;
    }

    /**
     * PUT /api/akun/profil   (butuh token)
     * Isi: nama, hp. Email tidak bisa diubah dari aplikasi.
     */
    public function ubahProfil(Request $request)
    {
        $pengguna = $request->user();
        if ($pengguna->status === 'Diblokir') {
            $pengguna->currentAccessToken()->delete();

            return $this->jawabDiblokir();
        }

        $data = $request->validate([
            'nama' => ['sometimes', 'required', 'string', 'min:3', 'max:255'],
            'hp' => ['sometimes', ...self::aturanHp()],
        ], self::PESAN);

        // Nomor HP hanya diperiksa kalau memang diganti, karena data contoh
        // lama boleh punya nomor yang sama (Sarah & Budi di DATA_AWAL).
        if (isset($data['hp'])
            && Pengguna::rapikanHp($data['hp']) !== Pengguna::rapikanHp($pengguna->hp)
            && Pengguna::denganHp($data['hp'])->where('id', '!=', $pengguna->id)->exists()) {
            throw ValidationException::withMessages([
                'hp' => 'Nomor telepon ini sudah dipakai akun lain.',
            ]);
        }

        $pengguna->update(array_map('trim', $data));

        return $pengguna->fresh();
    }

    /**
     * POST /api/akun/keluar   (butuh token)
     * Menghapus token yang sedang dipakai, sehingga tidak berlaku lagi.
     */
    public function keluar(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['pesan' => 'Berhasil keluar.']);
    }

    private function jawabDiblokir()
    {
        return response()->json([
            'message' => 'Akunmu sedang diblokir oleh admin. Hubungi Pusat Bantuan untuk informasi lebih lanjut.',
        ], 403);
    }
}
