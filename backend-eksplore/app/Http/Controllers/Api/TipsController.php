<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Tips;
use Illuminate\Http\Request;

class TipsController extends Controller
{
    /**
     * GET /api/tips
     * TERBUKA (aplikasi Flutter): hanya artikel berstatus Terbit (bukan Draf).
     * Admin melihat SEMUA artikel lewat GET /api/admin/semua.
     */
    public function index()
    {
        return Tips::where('status', 'Terbit')->orderBy('id')->get();
    }

    /**
     * POST /api/tips
     * Menambah artikel baru.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $tips = Tips::create($data);

        return response()->json($tips->fresh(), 201);
    }

    /**
     * GET /api/tips/{id}
     * Menampilkan satu artikel.
     */
    public function show(Tips $tips)
    {
        return $tips;
    }

    /**
     * PUT/PATCH /api/tips/{id}
     * Mengubah artikel. Kolom yang tidak dikirim tidak ikut berubah.
     */
    public function update(Request $request, Tips $tips)
    {
        $data = $request->validate($this->aturan(wajib: false));

        $tips->update($data);

        return $tips->fresh();
    }

    /**
     * DELETE /api/tips/{id}
     * Menghapus artikel.
     */
    public function destroy(Tips $tips)
    {
        $tips->delete();

        return response()->json(['pesan' => 'Artikel berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form tips di admin).
     * Saat menambah: judul wajib diisi.
     */
    private function aturan(bool $wajib): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'judul' => [$perlu, 'string', 'max:255'],
            'kategori' => ['sometimes', 'in:Tips Perjalanan,Ramah Lingkungan,Budaya,Kuliner'],
            'ringkasan' => ['sometimes', 'nullable', 'string'],
            'status' => ['sometimes', 'in:Terbit,Draf'],
        ];
    }
}
