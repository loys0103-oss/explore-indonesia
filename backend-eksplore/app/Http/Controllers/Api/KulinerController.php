<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Kuliner;
use Illuminate\Http\Request;

class KulinerController extends Controller
{
    /**
     * GET /api/kuliner
     * TERBUKA (aplikasi Flutter): hanya resto berstatus Aktif.
     * Admin melihat SEMUA resto lewat GET /api/admin/semua.
     */
    public function index()
    {
        return Kuliner::where('status', 'Aktif')->orderBy('id')->get();
    }

    /**
     * POST /api/kuliner
     * Menambah resto baru.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $kuliner = Kuliner::create($data);

        return response()->json($kuliner->fresh(), 201);
    }

    /**
     * GET /api/kuliner/{id}
     * Menampilkan satu resto.
     */
    public function show(Kuliner $kuliner)
    {
        return $kuliner;
    }

    /**
     * PUT/PATCH /api/kuliner/{id}
     * Mengubah resto. Kolom yang tidak dikirim tidak ikut berubah.
     */
    public function update(Request $request, Kuliner $kuliner)
    {
        $data = $request->validate($this->aturan(wajib: false));

        $kuliner->update($data);

        return $kuliner->fresh();
    }

    /**
     * DELETE /api/kuliner/{id}
     * Menghapus resto.
     */
    public function destroy(Kuliner $kuliner)
    {
        $kuliner->delete();

        return response()->json(['pesan' => 'Resto berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form kuliner di admin).
     * Saat menambah: nama & destinasi wajib diisi.
     * "destinasi" harus nama destinasi yang memang ada di tabel destinasi.
     */
    private function aturan(bool $wajib): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'nama' => [$perlu, 'string', 'max:255'],
            'destinasi' => [$perlu, 'string', 'exists:destinasi,nama'],
            'jenis' => ['sometimes', 'nullable', 'string', 'max:255'],
            'hargaRata' => ['sometimes', 'integer', 'min:0'],
            'jamBuka' => ['sometimes', 'nullable', 'string', 'max:255'],
            'rating' => ['sometimes', 'numeric', 'min:0', 'max:5'],
            'status' => ['sometimes', 'in:Aktif,Nonaktif'],
        ];
    }
}
