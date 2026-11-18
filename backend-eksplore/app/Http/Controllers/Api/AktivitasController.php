<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Aktivitas;
use Illuminate\Http\Request;

class AktivitasController extends Controller
{
    /**
     * GET /api/aktivitas
     * TERBUKA (aplikasi Flutter): hanya aktivitas berstatus Aktif.
     * Admin melihat SEMUA aktivitas lewat GET /api/admin/semua.
     */
    public function index()
    {
        return Aktivitas::where('status', 'Aktif')->orderBy('id')->get();
    }

    /**
     * POST /api/aktivitas
     * Menambah aktivitas baru.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $aktivitas = Aktivitas::create($data);

        return response()->json($aktivitas->fresh(), 201);
    }

    /**
     * GET /api/aktivitas/{id}
     * Menampilkan satu aktivitas.
     */
    public function show(Aktivitas $aktivitas)
    {
        return $aktivitas;
    }

    /**
     * PUT/PATCH /api/aktivitas/{id}
     * Mengubah aktivitas. Kolom yang tidak dikirim tidak ikut berubah.
     */
    public function update(Request $request, Aktivitas $aktivitas)
    {
        $data = $request->validate($this->aturan(wajib: false));

        $aktivitas->update($data);

        return $aktivitas->fresh();
    }

    /**
     * DELETE /api/aktivitas/{id}
     * Menghapus aktivitas.
     */
    public function destroy(Aktivitas $aktivitas)
    {
        $aktivitas->delete();

        return response()->json(['pesan' => 'Aktivitas berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form aktivitas di admin).
     * Saat menambah: nama & destinasi wajib diisi.
     * Saat mengubah: semua kolom boleh tidak dikirim.
     * "destinasi" harus nama destinasi yang memang ada di tabel destinasi.
     */
    private function aturan(bool $wajib): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'nama' => [$perlu, 'string', 'max:255'],
            'destinasi' => [$perlu, 'string', 'exists:destinasi,nama'],
            'harga' => ['sometimes', 'integer', 'min:0'],
            'kuota' => ['sometimes', 'integer', 'min:0'],
            'status' => ['sometimes', 'in:Aktif,Nonaktif'],
            'deskripsi' => ['sometimes', 'nullable', 'string'],
        ];
    }
}
