<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PengeluaranRencana;
use App\Models\Pengguna;
use App\Models\Rencana;
use App\Support\PembagianBiaya;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/**
 * Rencana Liburan Bersama — Langkah 4: pengeluaran & pembagian biaya.
 *
 * Semua alamat butuh token WISATAWAN dan hanya untuk ANGGOTA grup
 * (bukan anggota -> 404, lihat Rencana::untukAnggota).
 *
 * - Anggota mencatat pengeluaran: judul, kategori, jumlah, dan SIAPA yang
 *   sudah membayar (boleh dirinya sendiri atau anggota lain).
 * - Mengubah/menghapus catatan: hanya pembayarnya atau pembuat grup.
 * - Pembagian biaya dihitung otomatis (lihat App\Support\PembagianBiaya).
 */
class PengeluaranController extends Controller
{
    private const PESAN = [
        'judul.required' => 'Nama pengeluaran wajib diisi.',
        'judul.max' => 'Nama pengeluaran maksimal 100 huruf.',
        'kategori.in' => 'Kategori harus Transportasi, Penginapan, Makan, Tiket, atau Lainnya.',
        'jumlah.required' => 'Jumlah wajib diisi.',
        'jumlah.integer' => 'Jumlah harus berupa angka rupiah tanpa titik.',
        'jumlah.min' => 'Jumlah minimal Rp1.',
        'jumlah.max' => 'Jumlah terlalu besar.',
        'tanggal.date' => 'Tanggal belum benar.',
    ];

    /**
     * GET /api/akun/rencana/{id}/pengeluaran
     * Jawaban: {daftar: [...pengeluaran terbaru dulu], pembagian: {...}}
     */
    public function index(Request $request, int $id)
    {
        $rencana = Rencana::untukAnggota($id, $request->user()->id);

        return $this->ringkasan($rencana, $request->user()->id);
    }

    /**
     * POST /api/akun/rencana/{id}/pengeluaran
     * Isi: {judul, kategori?, jumlah, pembayar_id?, tanggal?}
     * pembayar_id kosong = saya sendiri yang membayar.
     * Jawaban: ringkasan terbaru (daftar + pembagian), supaya layar
     * langsung bisa diperbarui.
     */
    public function store(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $data = $this->periksa($request, $rencana, $saya);

        $rencana->pengeluaran()->create($data);

        return response()->json($this->ringkasan($rencana, $saya), 201);
    }

    /**
     * PUT /api/akun/rencana/{id}/pengeluaran/{pengeluaranId}
     * Isinya sama dengan POST. Hanya pembayar atau pembuat grup.
     */
    public function update(Request $request, int $id, int $pengeluaranId)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $pengeluaran = $this->bolehDiubah($rencana, $pengeluaranId, $saya);

        $pengeluaran->update($this->periksa($request, $rencana, $saya));

        return $this->ringkasan($rencana, $saya);
    }

    /**
     * DELETE /api/akun/rencana/{id}/pengeluaran/{pengeluaranId}
     * Hanya pembayar atau pembuat grup.
     */
    public function destroy(Request $request, int $id, int $pengeluaranId)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $this->bolehDiubah($rencana, $pengeluaranId, $saya)->delete();

        return $this->ringkasan($rencana, $saya);
    }

    // ================================================================ bantuan

    private function periksa(Request $request, Rencana $rencana, int $saya): array
    {
        $data = $request->validate([
            'judul' => ['required', 'string', 'max:100'],
            'kategori' => ['nullable', Rule::in(PengeluaranRencana::KATEGORI)],
            'jumlah' => ['required', 'integer', 'min:1', 'max:1000000000'],
            'pembayar_id' => ['nullable', 'integer'],
            'tanggal' => ['nullable', 'date'],
        ], self::PESAN);

        $pembayar = $data['pembayar_id'] ?? $saya;
        if (! $rencana->punyaAnggota($pembayar)) {
            throw ValidationException::withMessages(['pembayar_id' => 'Pembayar harus anggota rencana ini.']);
        }

        return [
            'judul' => trim($data['judul']),
            'kategori' => $data['kategori'] ?? 'Lainnya',
            'jumlah' => (int) $data['jumlah'],
            'pembayar_id' => $pembayar,
            'tanggal' => $data['tanggal'] ?? null,
        ];
    }

    private function bolehDiubah(Rencana $rencana, int $pengeluaranId, int $saya): PengeluaranRencana
    {
        $pengeluaran = $rencana->pengeluaran()->find($pengeluaranId);
        if (! $pengeluaran) {
            abort(response()->json(['message' => 'Pengeluaran tidak ditemukan.'], 404));
        }
        if ($pengeluaran->pembayar_id !== $saya && $rencana->pembuat_id !== $saya) {
            abort(response()->json([
                'message' => 'Hanya pembayar atau pembuat rencana yang bisa mengubah pengeluaran ini.',
            ], 403));
        }

        return $pengeluaran;
    }

    /** Daftar pengeluaran + hasil pembagian biaya. */
    private function ringkasan(Rencana $rencana, int $saya): array
    {
        $daftar = $rencana->pengeluaran()
            ->with('pembayar:id,nama')
            ->orderByDesc('id')                 // yang terakhir dicatat di atas
            ->get();

        // Anggota urut sesuai waktu bergabung: [pengguna_id => nama].
        $anggota = $rencana->anggota()->with('pengguna:id,nama')
            ->orderBy('bergabung')->orderBy('id')->get()
            ->mapWithKeys(fn ($a) => [$a->pengguna_id => $a->pengguna?->nama])
            ->all();

        // Nama pembayar yang sudah keluar dari grup.
        $idLain = $daftar->pluck('pembayar_id')->unique()->diff(array_keys($anggota));
        $namaLain = Pengguna::whereIn('id', $idLain)->pluck('nama', 'id')->all();

        $pembagian = PembagianBiaya::hitung(
            $anggota,
            $daftar->map(fn ($p) => ['pembayar_id' => $p->pembayar_id, 'jumlah' => $p->jumlah])->all(),
            $namaLain,
        );

        return [
            'daftar' => $daftar->map(fn (PengeluaranRencana $p) => [
                'id' => $p->id,
                'judul' => $p->judul,
                'kategori' => $p->kategori,
                'jumlah' => $p->jumlah,
                'tanggal' => $p->tanggal?->format('Y-m-d'),
                'pembayar' => ['pengguna_id' => $p->pembayar_id, 'nama' => $p->pembayar?->nama],
                'bisa_diubah' => $p->pembayar_id === $saya || $rencana->pembuat_id === $saya,
            ])->values(),
            'pembagian' => $pembagian,
        ];
    }
}
