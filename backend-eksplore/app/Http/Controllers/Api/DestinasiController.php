<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Destinasi;
use Illuminate\Http\Request;

class DestinasiController extends Controller
{
    /**
     * GET /api/destinasi
     * Menampilkan semua destinasi, urut dari id terkecil.
     */
    public function index()
    {
        return Destinasi::orderBy('id')->get();
    }

    /**
     * POST /api/destinasi
     * Menambah destinasi baru.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $destinasi = Destinasi::create($data);

        return response()->json($destinasi->fresh(), 201);
    }

    /**
     * GET /api/destinasi/{id}
     * Menampilkan satu destinasi.
     */
    public function show(Destinasi $destinasi)
    {
        return $destinasi;
    }

    /**
     * PUT/PATCH /api/destinasi/{id}
     * Mengubah destinasi. Kolom yang tidak dikirim tidak ikut berubah.
     */
    public function update(Request $request, Destinasi $destinasi)
    {
        $data = $request->validate($this->aturan(wajib: false));

        $destinasi->update($data);

        return $destinasi->fresh();
    }

    /**
     * DELETE /api/destinasi/{id}
     * Menghapus destinasi.
     */
    public function destroy(Destinasi $destinasi)
    {
        $destinasi->delete();

        return response()->json(['pesan' => 'Destinasi berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian (mengikuti form destinasi di admin).
     * Saat menambah: nama, provinsi, harga wajib diisi.
     * Saat mengubah: semua kolom boleh tidak dikirim.
     */
    private function aturan(bool $wajib): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            'nama' => [$perlu, 'string', 'max:255'],
            'provinsi' => [$perlu, 'string', 'max:255'],
            'kategori' => ['sometimes', 'in:Alam,Pantai,Kuliner'],
            'harga' => [$perlu, 'integer', 'min:0'],
            'rating' => ['sometimes', 'numeric', 'min:0', 'max:5'],
            'status' => ['sometimes', 'in:Aktif,Draf,Nonaktif'],
            'populer' => ['sometimes', 'boolean'],
            'deskripsi' => ['sometimes', 'nullable', 'string'],
            'alamat' => ['sometimes', 'nullable', 'string', 'max:255'],
            // Kolom tambahan untuk aplikasi Flutter (semuanya boleh kosong):
            'ringkasan' => ['sometimes', 'nullable', 'string', 'max:255'],
            'jamBuka' => ['sometimes', 'nullable', 'string', 'max:255'],
            'latitude' => ['sometimes', 'nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['sometimes', 'nullable', 'numeric', 'between:-180,180'],
            'label' => ['sometimes', 'nullable', 'array'],
            'label.*' => ['string', 'max:50'],
            'subkategori' => ['sometimes', 'nullable', 'in:Gunung,Air Terjun,Danau,Hutan,Bukit'],
            // Hanya nama file gambar (tanpa folder), mis. 'bromo.jpg'.
            'foto' => ['sometimes', 'nullable', 'string', 'max:100', 'regex:/^[A-Za-z0-9_\-]+\.(jpg|jpeg|png|webp)$/i'],
        ];
    }
}
