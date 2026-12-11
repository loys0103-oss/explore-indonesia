<?php

use App\Http\Controllers\Api\AdminAuthController;
use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AkunController;
use App\Http\Controllers\Api\AktivitasController;
use App\Http\Controllers\Api\DestinasiController;
use App\Http\Controllers\Api\FavoritController;
use App\Http\Controllers\Api\KulinerController;
use App\Http\Controllers\Api\NotifikasiController;
use App\Http\Controllers\Api\PembayaranController;
use App\Http\Controllers\Api\PemesananController;
use App\Http\Controllers\Api\PengeluaranController;
use App\Http\Controllers\Api\PenggunaController;
use App\Http\Controllers\Api\PesananSayaController;
use App\Http\Controllers\Api\PromoController;
use App\Http\Controllers\Api\RencanaController;
use App\Http\Controllers\Api\TipsController;
use App\Http\Controllers\Api\UlasanController;
use App\Http\Controllers\Api\UsulanController;
use Illuminate\Support\Facades\Route;

/*
 * API dibagi TIGA kelompok (Tahap 7: mengunci admin):
 *   1. AKUN WISATAWAN  -> butuh token wisatawan (aplikasi Flutter)
 *   2. ADMIN UTAMA     -> butuh token admin (halaman admin)
 *   3. TERBUKA         -> tanpa login, hanya data yang boleh dilihat semua orang
 */

// =====================================================================
// 1. AKUN WISATAWAN (aplikasi Flutter) — Langkah 5.
// Daftar & masuk dibatasi 10 kali per menit, supaya kata sandi tidak bisa
// ditebak dengan mencoba berkali-kali.
// =====================================================================
Route::prefix('akun')->group(function () {
    Route::middleware('throttle:10,1')->group(function () {
        Route::post('daftar', [AkunController::class, 'daftar']);
        Route::post('masuk', [AkunController::class, 'masuk']);
    });
    // Butuh token WISATAWAN: header "Authorization: Bearer <token>".
    // Token admin ditolak (403) oleh penjaga "wisatawan".
    Route::middleware(['auth:sanctum', 'wisatawan'])->group(function () {
        Route::get('profil', [AkunController::class, 'profil']);
        Route::put('profil', [AkunController::class, 'ubahProfil']);
        Route::post('keluar', [AkunController::class, 'keluar']);

        // Favorit milik pengguna yang login (Langkah 6).
        Route::get('favorit', [FavoritController::class, 'index']);
        Route::post('favorit', [FavoritController::class, 'store']);
        Route::delete('favorit/{destinasiId}', [FavoritController::class, 'destroy'])
            ->whereNumber('destinasiId');

        // Pemesanan milik pengguna yang login (Langkah 7).
        Route::post('pemesanan/hitung', [PesananSayaController::class, 'hitung']);
        Route::post('pemesanan', [PesananSayaController::class, 'store']);
        Route::get('pemesanan', [PesananSayaController::class, 'index']);
        Route::get('pemesanan/{id}', [PesananSayaController::class, 'show'])->whereNumber('id');
        Route::post('pemesanan/{id}/bayar', [PesananSayaController::class, 'bayar'])->whereNumber('id');
        Route::get('pemesanan/{id}/etiket', [PesananSayaController::class, 'etiket'])->whereNumber('id');
        Route::post('pemesanan/{id}/ulasan', [PesananSayaController::class, 'ulas'])->whereNumber('id');

        // Rencana Liburan Bersama (Langkah 2: grup & undangan).
        Route::get('rencana', [RencanaController::class, 'index']);
        Route::post('rencana', [RencanaController::class, 'store']);
        Route::get('rencana/{id}', [RencanaController::class, 'show'])->whereNumber('id');
        Route::put('rencana/{id}', [RencanaController::class, 'update'])->whereNumber('id');
        Route::delete('rencana/{id}', [RencanaController::class, 'destroy'])->whereNumber('id');
        Route::post('rencana/{id}/keluar', [RencanaController::class, 'keluar'])->whereNumber('id');
        // Rencana Liburan Bersama (Langkah 3: usulan destinasi & voting).
        Route::get('rencana/{id}/usulan', [UsulanController::class, 'index'])->whereNumber('id');
        Route::post('rencana/{id}/usulan', [UsulanController::class, 'store'])->whereNumber('id');
        Route::delete('rencana/{id}/usulan/{usulanId}', [UsulanController::class, 'destroy'])
            ->whereNumber(['id', 'usulanId']);
        Route::post('rencana/{id}/usulan/{usulanId}/suara', [UsulanController::class, 'pilih'])
            ->whereNumber(['id', 'usulanId']);
        Route::delete('rencana/{id}/usulan/{usulanId}/suara', [UsulanController::class, 'batalPilih'])
            ->whereNumber(['id', 'usulanId']);
        // Tetapkan destinasi final (menutup voting) / buka voting lagi. Khusus pembuat.
        Route::post('rencana/{id}/usulan/{usulanId}/tetapkan', [UsulanController::class, 'tetapkan'])
            ->whereNumber(['id', 'usulanId']);
        Route::delete('rencana/{id}/tetapkan', [UsulanController::class, 'bukaLagi'])->whereNumber('id');
        // Rencana Liburan Bersama (Langkah 4: pengeluaran & pembagian biaya).
        Route::get('rencana/{id}/pengeluaran', [PengeluaranController::class, 'index'])->whereNumber('id');
        Route::post('rencana/{id}/pengeluaran', [PengeluaranController::class, 'store'])->whereNumber('id');
        Route::put('rencana/{id}/pengeluaran/{pengeluaranId}', [PengeluaranController::class, 'update'])
            ->whereNumber(['id', 'pengeluaranId']);
        Route::delete('rencana/{id}/pengeluaran/{pengeluaranId}', [PengeluaranController::class, 'destroy'])
            ->whereNumber(['id', 'pengeluaranId']);
        // Tandai transfer "siapa bayar ke siapa" sudah lunas / batalkan.
        Route::post('rencana/{id}/pelunasan', [PengeluaranController::class, 'lunasi'])->whereNumber('id');
        Route::delete('rencana/{id}/pelunasan/{pelunasanId}', [PengeluaranController::class, 'batalLunas'])
            ->whereNumber(['id', 'pelunasanId']);
        // Undangan dibatasi 20 kali per menit, supaya kode tidak bisa ditebak
        // dengan mencoba berkali-kali.
        Route::middleware('throttle:20,1')->group(function () {
            Route::get('rencana/undangan/{kode}', [RencanaController::class, 'lihatUndangan']);
            Route::post('rencana/gabung', [RencanaController::class, 'gabung']);
        });
    });
});

// =====================================================================
// 2. ADMIN UTAMA (halaman resources/admin/index.html) — Tahap 7.
// Masuk dibatasi 5 kali per menit supaya kata sandi tidak bisa ditebak.
// Semua rute lain di grup ini butuh token ADMIN: "auth:sanctum" menolak
// permintaan tanpa token (401), lalu "admin" menolak token wisatawan (403).
// Penjaga "server" diperiksa PALING DULU: semua API admin (termasuk masuk)
// hanya boleh dipakai dari laptop server (127.0.0.1 / localhost). Dari HP
// atau perangkat lain -> 403 "Halaman admin hanya bisa dibuka dari komputer server."
// =====================================================================
Route::post('admin/masuk', [AdminAuthController::class, 'masuk'])->middleware(['server', 'throttle:5,1']);

Route::middleware(['server', 'auth:sanctum', 'admin'])->group(function () {
    Route::get('admin/profil', [AdminAuthController::class, 'profil']);
    Route::post('admin/keluar', [AdminAuthController::class, 'keluar']);

    // Kesepuluh tabel LENGKAP (termasuk Draf/Nonaktif dan data pribadi)
    // dalam satu permintaan, dipakai saat halaman admin dibuka.
    Route::get('admin/semua', [AdminController::class, 'semua']);

    // Tambah (POST), lihat satu (GET /{id}), ubah (PUT/PATCH), hapus (DELETE).
    // Termasuk saklar, Tampilkan/Sembunyikan ulasan, dan Kirim Notifikasi.
    // Daftar (GET tanpa id) tabel-tabel ini ada di kelompok TERBUKA di bawah.
    foreach ([
        'destinasi' => DestinasiController::class,
        'aktivitas' => AktivitasController::class,
        'kuliner' => KulinerController::class,
        'tips' => TipsController::class,
        'pembayaran' => PembayaranController::class,
        'ulasan' => UlasanController::class,
        'notifikasi' => NotifikasiController::class,
    ] as $tabel => $controller) {
        Route::apiResource($tabel, $controller)
            ->except('index')
            ->parameters([$tabel => $tabel]);
    }

    // Tabel yang SELURUHNYA khusus admin (berisi data pribadi / kode promo):
    // daftar pengguna, semua pemesanan (termasuk konfirmasi), dan promo.
    Route::apiResource('pengguna', PenggunaController::class)
        ->parameters(['pengguna' => 'pengguna']);
    Route::apiResource('pemesanan', PemesananController::class)
        ->parameters(['pemesanan' => 'pemesanan']);
    Route::apiResource('promo', PromoController::class)
        ->parameters(['promo' => 'promo']);
});

// =====================================================================
// 3. TERBUKA (tanpa login) — dibaca aplikasi Flutter.
// Hanya data yang memang boleh dilihat semua orang:
//   destinasi Aktif, aktivitas & kuliner Aktif, tips Terbit,
//   ulasan Tampil, metode pembayaran aktif, pengumuman "Semua pengguna".
// (Penyaringannya ada di fungsi index() masing-masing controller.)
// =====================================================================
Route::get('destinasi', [DestinasiController::class, 'index']);
Route::get('destinasi/{destinasi}/pelengkap', [DestinasiController::class, 'pelengkap']);
Route::get('aktivitas', [AktivitasController::class, 'index']);
Route::get('kuliner', [KulinerController::class, 'index']);
Route::get('tips', [TipsController::class, 'index']);
Route::get('ulasan', [UlasanController::class, 'index']);
Route::get('pembayaran', [PembayaranController::class, 'index']);
Route::get('notifikasi', [NotifikasiController::class, 'index']);
