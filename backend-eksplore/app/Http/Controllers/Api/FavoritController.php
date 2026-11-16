<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Favorit;
use Illuminate\Http\Request;

/**
 * Favorit milik pengguna yang sedang login (Langkah 6).
 * Semua alamat di sini butuh token (auth:sanctum), dan pengguna hanya bisa
 * melihat/mengubah favoritnya SENDIRI: id pengguna diambil dari token,
 * bukan dari isian yang dikirim aplikasi.
 */
class FavoritController extends Controller
{
    /**
     * GET /api/akun/favorit
     * Daftar favorit, terbaru dulu: [{id, destinasi_id, dibuat}, ...]
     */
    public function index(Request $request)
    {
        return Favorit::where('pengguna_id', $request->user()->id)
            ->orderByDesc('dibuat')
            ->orderByDesc('id')
            ->get(['id', 'destinasi_id', 'dibuat']);
    }

    /**
     * POST /api/akun/favorit   isi: {destinasi_id}
     * Menambah favorit. Kalau sudah ada, tidak dobel (jawaban tetap berhasil).
     */
    public function store(Request $request)
    {
        $data = $request->validate([
            'destinasi_id' => ['required', 'integer', 'exists:destinasi,id'],
        ], [
            'destinasi_id.required' => 'Destinasi wajib dipilih.',
            'destinasi_id.exists' => 'Destinasi ini sudah tidak ada.',
        ]);

        $favorit = Favorit::firstOrCreate([
            'pengguna_id' => $request->user()->id,
            'destinasi_id' => $data['destinasi_id'],
        ]);

        return response()->json(
            $favorit->fresh()->only(['id', 'destinasi_id', 'dibuat']),
            $favorit->wasRecentlyCreated ? 201 : 200,
        );
    }

    /**
     * DELETE /api/akun/favorit/{destinasi_id}
     * Menghapus destinasi itu dari favorit. Kalau memang tidak ada, tetap
     * dianggap berhasil (hasil akhirnya sama: bukan favorit).
     */
    public function destroy(Request $request, int $destinasiId)
    {
        Favorit::where('pengguna_id', $request->user()->id)
            ->where('destinasi_id', $destinasiId)
            ->delete();

        return response()->json(['pesan' => 'Dihapus dari favorit.']);
    }
}
