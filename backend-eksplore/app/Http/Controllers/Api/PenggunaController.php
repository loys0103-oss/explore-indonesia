<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pengguna;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class PenggunaController extends Controller
{
    /**
     * GET /api/pengguna
     * Menampilkan semua pengguna, urut dari id terkecil.
     */
    public function index()
    {
        return Pengguna::orderBy('id')->get();
    }

    /**
     * POST /api/pengguna
     * Menambah pengguna baru. (Admin tidak punya tombol tambah;
     * ini disiapkan untuk pendaftaran dari aplikasi Flutter nanti.)
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $pengguna = Pengguna::create($data);

        return response()->json($pengguna->fresh(), 201);
    }

    /**
     * GET /api/pengguna/{id}
     * Menampilkan satu pengguna.
     */
    public function show(Pengguna $pengguna)
    {
        return $pengguna;
    }

    /**
     * PUT/PATCH /api/pengguna/{id}
     * Mengubah pengguna, termasuk status Aktif / Diblokir dari form Edit di admin.
     */
    public function update(Request $request, Pengguna $pengguna)
    {
        $data = $request->validate($this->aturan(wajib: false, idSendiri: $pengguna->id));

        $pengguna->update($data);

        // Diblokir admin -> semua token login pengguna ini dihapus, jadi
        // aplikasi Flutter-nya langsung tidak bisa dipakai lagi (harus login,
        // dan login akan ditolak selama statusnya Diblokir).
        if ($pengguna->status === 'Diblokir') {
            $pengguna->tokens()->delete();
        }

        return $pengguna->fresh();
    }

    /**
     * DELETE /api/pengguna/{id}
     * Menghapus pengguna.
     */
    public function destroy(Pengguna $pengguna)
    {
        $pengguna->tokens()->delete(); // token login ikut dihapus
        $pengguna->delete();

        return response()->json(['pesan' => 'Pengguna berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form pengguna di admin).
     * Email tidak boleh kembar dengan pengguna lain.
     */
    private function aturan(bool $wajib, ?int $idSendiri = null): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'nama' => [$perlu, 'string', 'max:255'],
            // Saat mengubah, email milik pengguna itu sendiri tidak dianggap kembar.
            'email' => [$perlu, 'email', 'max:255', Rule::unique('pengguna', 'email')->ignore($idSendiri)],
            'hp' => ['sometimes', 'nullable', 'string', 'max:50'],
            'bergabung' => ['sometimes', 'date'],
            'status' => ['sometimes', 'in:Aktif,Diblokir'],
        ];
    }
}
