<?php

use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AkunController;
use App\Http\Controllers\Api\AktivitasController;
use App\Http\Controllers\Api\DestinasiController;
use App\Http\Controllers\Api\FavoritController;
use App\Http\Controllers\Api\KulinerController;
use App\Http\Controllers\Api\NotifikasiController;
use App\Http\Controllers\Api\PembayaranController;
use App\Http\Controllers\Api\PemesananController;
use App\Http\Controllers\Api\PenggunaController;
use App\Http\Controllers\Api\PesananSayaController;
use App\Http\Controllers\Api\PromoController;
use App\Http\Controllers\Api\TipsController;
use App\Http\Controllers\Api\UlasanController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// Akun wisatawan (aplikasi Flutter) — Langkah 5.
// Daftar & masuk dibatasi 10 kali per menit, supaya kata sandi tidak bisa
// ditebak dengan mencoba berkali-kali.
Route::prefix('akun')->group(function () {
    Route::middleware('throttle:10,1')->group(function () {
        Route::post('daftar', [AkunController::class, 'daftar']);
        Route::post('masuk', [AkunController::class, 'masuk']);
    });
    // Butuh token: header "Authorization: Bearer <token>"
    Route::middleware('auth:sanctum')->group(function () {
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
    });
});

// Admin: ambil kesepuluh tabel sekaligus dalam satu permintaan (dipakai saat admin dibuka).
Route::get('admin/semua', [AdminController::class, 'semua']);

// Data pelengkap halaman Detail Wisata di aplikasi Flutter
// (ulasan Tampil + aktivitas Aktif + kuliner Aktif) dalam satu permintaan.
Route::get('destinasi/{destinasi}/pelengkap', [DestinasiController::class, 'pelengkap']);

// Destinasi: GET /api/destinasi, POST /api/destinasi,
// GET/PUT/PATCH/DELETE /api/destinasi/{destinasi}
Route::apiResource('destinasi', DestinasiController::class)
    ->parameters(['destinasi' => 'destinasi']);

// Aktivitas: GET /api/aktivitas, POST /api/aktivitas,
// GET/PUT/PATCH/DELETE /api/aktivitas/{aktivitas}
Route::apiResource('aktivitas', AktivitasController::class)
    ->parameters(['aktivitas' => 'aktivitas']);

// Kuliner, Tips, Pembayaran, Promo — pola alamatnya sama seperti di atas:
// GET /api/{tabel}, POST /api/{tabel}, GET/PUT/PATCH/DELETE /api/{tabel}/{id}
Route::apiResource('kuliner', KulinerController::class)
    ->parameters(['kuliner' => 'kuliner']);
Route::apiResource('tips', TipsController::class)
    ->parameters(['tips' => 'tips']);
Route::apiResource('pembayaran', PembayaranController::class)
    ->parameters(['pembayaran' => 'pembayaran']);
Route::apiResource('promo', PromoController::class)
    ->parameters(['promo' => 'promo']);

// Pengguna, Pemesanan, Ulasan, Notifikasi — pola alamatnya sama.
Route::apiResource('pengguna', PenggunaController::class)
    ->parameters(['pengguna' => 'pengguna']);
Route::apiResource('pemesanan', PemesananController::class)
    ->parameters(['pemesanan' => 'pemesanan']);
Route::apiResource('ulasan', UlasanController::class)
    ->parameters(['ulasan' => 'ulasan']);
Route::apiResource('notifikasi', NotifikasiController::class)
    ->parameters(['notifikasi' => 'notifikasi']);

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');
