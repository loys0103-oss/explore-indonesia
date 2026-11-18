<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pembayaran;
use Illuminate\Http\Request;

class PembayaranController extends Controller
{
    /**
     * GET /api/pembayaran
     * TERBUKA (aplikasi Flutter): hanya metode yang saklarnya aktif.
     * Admin melihat SEMUA metode lewat GET /api/admin/semua.
     */
    public function index()
    {
        return Pembayaran::where('aktif', true)->orderBy('id')->get();
    }

    /**
     * POST /api/pembayaran
     * Menambah metode pembayaran baru.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $pembayaran = Pembayaran::create($data);

        return response()->json($pembayaran->fresh(), 201);
    }

    /**
     * GET /api/pembayaran/{id}
     * Menampilkan satu metode pembayaran.
     */
    public function show(Pembayaran $pembayaran)
    {
        return $pembayaran;
    }

    /**
     * PUT/PATCH /api/pembayaran/{id}
     * Mengubah metode pembayaran. Kolom yang tidak dikirim tidak ikut berubah.
     * Saklar "Tampil di Aplikasi" di admin cukup mengirim {"aktif": true/false}.
     */
    public function update(Request $request, Pembayaran $pembayaran)
    {
        $data = $request->validate($this->aturan(wajib: false));

        $pembayaran->update($data);

        return $pembayaran->fresh();
    }

    /**
     * DELETE /api/pembayaran/{id}
     * Menghapus metode pembayaran.
     */
    public function destroy(Pembayaran $pembayaran)
    {
        $pembayaran->delete();

        return response()->json(['pesan' => 'Metode pembayaran berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form pembayaran di admin).
     * Saat menambah: nama wajib diisi.
     */
    private function aturan(bool $wajib): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'nama' => [$perlu, 'string', 'max:255'],
            'jenis' => ['sometimes', 'in:Virtual Account,E-Wallet,QR Code,Kartu Kredit'],
            'biaya' => ['sometimes', 'integer', 'min:0'],
            'aktif' => ['sometimes', 'boolean'],
        ];
    }
}
