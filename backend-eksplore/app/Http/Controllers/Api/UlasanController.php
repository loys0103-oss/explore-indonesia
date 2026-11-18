<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Ulasan;
use Illuminate\Http\Request;

class UlasanController extends Controller
{
    /**
     * GET /api/ulasan
     * TERBUKA (aplikasi Flutter): hanya ulasan berstatus Tampil.
     * Penanda akun & pesanan penulis (pengguna_id, pemesanan_id) tidak ikut dikirim.
     * Admin melihat SEMUA ulasan lewat GET /api/admin/semua.
     */
    public function index()
    {
        return Ulasan::where('status', 'Tampil')->orderBy('id')->get()
            ->makeHidden(['pengguna_id', 'pemesanan_id']);
    }

    /**
     * POST /api/ulasan
     * Menambah ulasan baru. (Admin tidak punya tombol tambah;
     * ini disiapkan untuk ulasan dari aplikasi Flutter nanti.)
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $ulasan = Ulasan::create($data);

        return response()->json($ulasan->fresh(), 201);
    }

    /**
     * GET /api/ulasan/{id}
     * Menampilkan satu ulasan.
     */
    public function show(Ulasan $ulasan)
    {
        return $ulasan;
    }

    /**
     * PUT/PATCH /api/ulasan/{id}
     * Mengubah ulasan. Tombol Tampilkan / Sembunyikan di admin
     * cukup mengirim {"status": "Tampil"} atau {"status": "Disembunyikan"}.
     */
    public function update(Request $request, Ulasan $ulasan)
    {
        $data = $request->validate($this->aturan(wajib: false));

        $ulasan->update($data);

        return $ulasan->fresh();
    }

    /**
     * DELETE /api/ulasan/{id}
     * Menghapus ulasan.
     */
    public function destroy(Ulasan $ulasan)
    {
        $ulasan->delete();

        return response()->json(['pesan' => 'Ulasan berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian.
     * Rating 1 – 5. "destinasi" harus nama destinasi yang ada.
     */
    private function aturan(bool $wajib): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'nama' => [$perlu, 'string', 'max:255'],
            'destinasi' => [$perlu, 'string', 'exists:destinasi,nama'],
            'rating' => [$perlu, 'integer', 'min:1', 'max:5'],
            'komentar' => ['sometimes', 'nullable', 'string'],
            'tanggal' => ['sometimes', 'date'],
            'status' => ['sometimes', 'in:Tampil,Disembunyikan'],
        ];
    }
}
