<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Pemesanan;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class PemesananController extends Controller
{
    /** Status pesanan yang boleh dipakai (sama dengan filter di admin). */
    private const STATUS = [
        'Menunggu Pembayaran', 'Menunggu Konfirmasi', 'Dikonfirmasi',
        'Selesai', 'Dibatalkan', 'Gagal',
    ];

    /**
     * GET /api/pemesanan
     * Menampilkan semua pesanan, TERBARU di atas (lihat urutTerbaru).
     */
    public function index()
    {
        return self::urutTerbaru(Pemesanan::query())->get();
    }

    /**
     * Urutan pesanan terbaru dulu: tanggal pesan terbaru, lalu id terbesar
     * (kalau tanggalnya sama). Dipakai juga oleh GET /api/admin/semua.
     * Sama dengan urutPesananTerbaru di halaman admin.
     */
    public static function urutTerbaru($query)
    {
        return $query->orderByDesc('tglPesan')->orderByDesc('id');
    }

    /**
     * POST /api/pemesanan
     * Menambah pesanan baru. (Admin tidak punya tombol tambah;
     * ini disiapkan untuk pemesanan dari aplikasi Flutter nanti.)
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(wajib: true));

        $pemesanan = Pemesanan::create($data);

        return response()->json($pemesanan->fresh(), 201);
    }

    /**
     * GET /api/pemesanan/{id}
     * Menampilkan satu pesanan.
     */
    public function show(Pemesanan $pemesanan)
    {
        return $pemesanan;
    }

    /**
     * PUT/PATCH /api/pemesanan/{id}
     * Mengubah pesanan. Tombol Konfirmasi / Tolak / Batalkan / Tandai Selesai
     * di admin cukup mengirim {"status": "..."}.
     */
    public function update(Request $request, Pemesanan $pemesanan)
    {
        $data = $request->validate($this->aturan(wajib: false, idSendiri: $pemesanan->id));

        $pemesanan->update($data);

        return $pemesanan->fresh();
    }

    /**
     * DELETE /api/pemesanan/{id}
     * Menghapus pesanan.
     */
    public function destroy(Pemesanan $pemesanan)
    {
        $pemesanan->delete();

        return response()->json(['pesan' => 'Pesanan berhasil dihapus']);
    }

    /**
     * Aturan pemeriksaan isian.
     * Kode booking tidak boleh kembar. "destinasi" harus nama destinasi yang ada.
     */
    private function aturan(bool $wajib, ?int $idSendiri = null): array
    {
        $perlu = $wajib ? 'required' : 'sometimes';

        return [
            // Saat mengubah, kode milik pesanan itu sendiri tidak dianggap kembar.
            'kode' => [$perlu, 'string', 'max:50', Rule::unique('pemesanan', 'kode')->ignore($idSendiri)],
            'nama' => [$perlu, 'string', 'max:255'],
            'email' => [$perlu, 'email', 'max:255'],
            'hp' => ['sometimes', 'nullable', 'string', 'max:50'],
            'destinasi' => [$perlu, 'string', 'exists:destinasi,nama'],
            'tglPesan' => ['sometimes', 'date'],
            'tglKunjung' => [$perlu, 'string', 'max:100'],
            'jumlah' => [$perlu, 'integer', 'min:1'],
            'total' => ['sometimes', 'integer', 'min:0'],
            'metode' => ['sometimes', 'nullable', 'string', 'max:255'],
            'status' => ['sometimes', Rule::in(self::STATUS)],
        ];
    }
}
