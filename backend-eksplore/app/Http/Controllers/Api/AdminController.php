<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Aktivitas;
use App\Models\Destinasi;
use App\Models\Kuliner;
use App\Models\Notifikasi;
use App\Models\Pembayaran;
use App\Models\Pemesanan;
use App\Models\Pengguna;
use App\Models\Promo;
use App\Models\Tips;
use App\Models\Ulasan;

class AdminController extends Controller
{
    /**
     * Daftar tabel yang dikirim sekaligus, beserta modelnya.
     * Nama kunci = nama tabel = nama di DI_SERVER pada file admin.
     */
    private const TABEL = [
        'destinasi' => Destinasi::class,
        'aktivitas' => Aktivitas::class,
        'kuliner' => Kuliner::class,
        'tips' => Tips::class,
        'pembayaran' => Pembayaran::class,
        'promo' => Promo::class,
        'pengguna' => Pengguna::class,
        'pemesanan' => Pemesanan::class,
        'ulasan' => Ulasan::class,
        'notifikasi' => Notifikasi::class,
    ];

    /**
     * GET /api/admin/semua
     * Mengirim isi kesepuluh tabel dalam SATU jawaban, supaya halaman admin
     * cukup sekali tersambung ke server saat pertama dibuka (jauh lebih cepat
     * daripada 10 permintaan terpisah).
     *
     * Bentuk jawaban: {"destinasi": [...], "aktivitas": [...], ...}
     * Isi tiap tabel sama persis dengan GET /api/{tabel}.
     */
    public function semua()
    {
        $hasil = [];

        foreach (self::TABEL as $nama => $model) {
            $hasil[$nama] = $nama === 'pemesanan'
                ? PemesananController::urutTerbaru(Pemesanan::query())->get()   // terbaru di atas
                : $model::orderBy('id')->get();
        }

        return response()->json($hasil);
    }
}
