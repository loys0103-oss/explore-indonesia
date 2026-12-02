<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

/*
 * Halaman admin (Admin Utama).
 *
 * File-nya SENGAJA disimpan di resources/admin/index.html, BUKAN di folder
 * public. File di folder public dikirim langsung oleh server tanpa melewati
 * Laravel, jadi penjaga apa pun tidak bisa menghalanginya. Dengan disajikan
 * lewat rute ini, penjaga "server" (HanyaDariServer) selalu ikut memeriksa:
 * halaman ini hanya bisa dibuka dari laptop server (localhost / 127.0.0.1).
 *
 * Alamatnya tetap sama seperti dulu: http://127.0.0.1:8000/admin/index.html
 * (atau cukup http://127.0.0.1:8000/admin).
 */
Route::middleware('server')->group(function () {
    $halamanAdmin = fn () => response(file_get_contents(resource_path('admin/index.html')), 200, [
        'Content-Type' => 'text/html; charset=utf-8',
        'Cache-Control' => 'no-store',          // selalu memakai versi terbaru
        'X-Frame-Options' => 'DENY',            // tidak boleh dimuat di dalam halaman lain
    ]);
    Route::get('/admin', $halamanAdmin);
    Route::get('/admin/index.html', $halamanAdmin);
});
