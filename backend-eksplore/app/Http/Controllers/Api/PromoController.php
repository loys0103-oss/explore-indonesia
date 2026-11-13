<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Promo;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class PromoController extends Controller
{
    /**
     * GET /api/promo
     * Menampilkan semua promo, urut dari id terkecil.
     */
    public function index()
    {
        return Promo::orderBy('id')->get();
    }

    /**
     * POST /api/promo
     * Menambah promo baru.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $promo = Promo::create($data);

        return response()->json($promo->fresh(), 201);
    }

    /**
     * GET /api/promo/{id}
     * Menampilkan satu promo.
     */
    public function show(Promo $promo)
    {
        return $promo;
    }

    /**
     * PUT/PATCH /api/promo/{id}
     * Mengubah promo. Kolom yang tidak dikirim tidak ikut berubah.
     * Saklar "Aktif" di admin cukup mengirim {"aktif": true/false}.
     */
    public function update(Request $request, Promo $promo)
    {
        $data = $request->validate($this->aturan(wajib: false, idSendiri: $promo->id));

        $promo->update($data);

        return $promo->fresh();
    }

    /**
     * DELETE /api/promo/{id}
     * Menghapus promo.
     */
    public function destroy(Promo $promo)
    {
        $promo->delete();

        return response()->json(['pesan' => 'Promo berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form promo di admin).
     * Saat menambah: kode & diskon wajib diisi.
     * Kode promo tidak boleh kembar dengan promo lain.
     */
    private function aturan(bool $wajib, ?int $idSendiri = null): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            // Saat mengubah, kode milik promo itu sendiri tidak dianggap kembar.
            'kode' => [$perlu, 'string', 'max:50', Rule::unique('promo', 'kode')->ignore($idSendiri)],
            'diskon' => [$perlu, 'integer', 'min:0', 'max:100'],
            'untuk' => ['sometimes', 'nullable', 'string', 'max:255'],
            'berlaku' => ['sometimes', 'nullable', 'date'],
            'kuota' => ['sometimes', 'integer', 'min:0'],
            'terpakai' => ['sometimes', 'integer', 'min:0'],
            'aktif' => ['sometimes', 'boolean'],
        ];
    }
}
