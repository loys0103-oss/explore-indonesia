<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Notifikasi;
use Illuminate\Http\Request;

class NotifikasiController extends Controller
{
    /**
     * GET /api/notifikasi
     * TERBUKA (aplikasi Flutter): hanya pengumuman untuk "Semua pengguna".
     * Notifikasi "Pengguna tertentu" bisa berisi data pesanan seseorang,
     * jadi hanya terlihat oleh admin (GET /api/admin/semua).
     */
    public function index()
    {
        return Notifikasi::where('tujuan', 'Semua pengguna')->orderBy('id')->get();
    }

    /**
     * POST /api/notifikasi
     * Mengirim (menyimpan) notifikasi baru — dipakai tombol "Kirim Notifikasi" di admin.
     * Kalau tanggal tidak dikirim, otomatis diisi tanggal hari ini.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $notifikasi = Notifikasi::create($data);

        return response()->json($notifikasi->fresh(), 201);
    }

    /**
     * GET /api/notifikasi/{id}
     * Menampilkan satu notifikasi.
     */
    public function show(Notifikasi $notifikasi)
    {
        return $notifikasi;
    }

    /**
     * PUT/PATCH /api/notifikasi/{id}
     * Mengubah notifikasi. Kolom yang tidak dikirim tidak ikut berubah.
     */
    public function update(Request $request, Notifikasi $notifikasi)
    {
        $data = $request->validate($this->aturan(wajib: false));

        $notifikasi->update($data);

        return $notifikasi->fresh();
    }

    /**
     * DELETE /api/notifikasi/{id}
     * Menghapus notifikasi.
     */
    public function destroy(Notifikasi $notifikasi)
    {
        $notifikasi->delete();

        return response()->json(['pesan' => 'Notifikasi berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form notifikasi di admin).
     * Judul & pesan wajib diisi saat mengirim.
     */
    private function aturan(bool $wajib): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'judul' => [$perlu, 'string', 'max:255'],
            'pesan' => [$perlu, 'string'],
            'tujuan' => ['sometimes', 'in:Semua pengguna,Pengguna tertentu'],
            'tanggal' => ['sometimes', 'date'],
        ];
    }
}
