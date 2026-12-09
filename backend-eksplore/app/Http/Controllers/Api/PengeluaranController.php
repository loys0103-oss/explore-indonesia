<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PelunasanRencana;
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

    /**
     * POST /api/akun/rencana/{id}/pelunasan
     * Isi: {dari_id, ke_id, jumlah}
     * Menandai bahwa [dari] SUDAH mentransfer [jumlah] ke [ke].
     *
     * - Hanya orang yang terlibat (pengirim atau penerima) yang boleh menandai.
     * - Jumlah tidak boleh melebihi utang [dari] atau piutang [ke] saat ini,
     *   supaya tidak ada yang "lunas" lebih dari seharusnya.
     *   Boleh lebih kecil (mis. dicicil).
     */
    public function lunasi(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);

        $data = $request->validate([
            'dari_id' => ['required', 'integer'],
            'ke_id' => ['required', 'integer', 'different:dari_id'],
            'jumlah' => ['required', 'integer', 'min:1', 'max:1000000000'],
        ], [
            'dari_id.required' => 'Pengirim wajib diisi.',
            'ke_id.required' => 'Penerima wajib diisi.',
            'ke_id.different' => 'Pengirim dan penerima tidak boleh orang yang sama.',
            'jumlah.required' => 'Jumlah wajib diisi.',
            'jumlah.integer' => 'Jumlah harus berupa angka rupiah tanpa titik.',
            'jumlah.min' => 'Jumlah minimal Rp1.',
            'jumlah.max' => 'Jumlah terlalu besar.',
        ]);
        $dari = (int) $data['dari_id'];
        $ke = (int) $data['ke_id'];
        $jumlah = (int) $data['jumlah'];

        if ($saya !== $dari && $saya !== $ke) {
            abort(response()->json([
                'message' => 'Hanya pengirim atau penerima yang bisa menandai transfer ini lunas.',
            ], 403));
        }

        // Cek terhadap saldo TERKINI: dari masih berutang, ke masih menunggu uang.
        $saldo = collect($this->ringkasan($rencana, $saya)['pembagian']['orang'])
            ->pluck('saldo', 'pengguna_id');
        $utang = -($saldo[$dari] ?? 0);
        $piutang = $saldo[$ke] ?? 0;
        if ($utang <= 0 || $piutang <= 0) {
            throw ValidationException::withMessages([
                'jumlah' => 'Tidak ada transfer yang perlu dilunasi antara kedua orang ini.',
            ]);
        }
        if ($jumlah > min($utang, $piutang)) {
            throw ValidationException::withMessages([
                'jumlah' => 'Jumlah melebihi yang perlu dilunasi (maksimal Rp'.number_format(min($utang, $piutang), 0, ',', '.').').',
            ]);
        }

        $rencana->pelunasan()->create([
            'dari_id' => $dari,
            'ke_id' => $ke,
            'jumlah' => $jumlah,
            'dicatat_oleh_id' => $saya,
        ]);

        return response()->json($this->ringkasan($rencana, $saya), 201);
    }

    /**
     * DELETE /api/akun/rencana/{id}/pelunasan/{pelunasanId}
     * Membatalkan tanda lunas (mis. salah tekan).
     * Boleh oleh pengirim, penerima, atau pembuat grup.
     */
    public function batalLunas(Request $request, int $id, int $pelunasanId)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);

        $pelunasan = $rencana->pelunasan()->find($pelunasanId);
        if (! $pelunasan) {
            abort(response()->json(['message' => 'Catatan pelunasan tidak ditemukan.'], 404));
        }
        if (! $this->bolehBatalLunas($rencana, $pelunasan, $saya)) {
            abort(response()->json([
                'message' => 'Hanya pengirim, penerima, atau pembuat rencana yang bisa membatalkan.',
            ], 403));
        }

        $pelunasan->delete();

        return $this->ringkasan($rencana, $saya);
    }

    // ================================================================ bantuan

    private function bolehBatalLunas(Rencana $rencana, PelunasanRencana $p, int $saya): bool
    {
        return in_array($saya, [$p->dari_id, $p->ke_id, $rencana->pembuat_id], true);
    }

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

        // Transfer yang sudah ditandai lunas (terbaru dulu).
        $lunas = $rencana->pelunasan()
            ->with(['dari:id,nama', 'ke:id,nama'])
            ->orderByDesc('id')
            ->get();

        // Nama pembayar / pengirim / penerima yang sudah keluar dari grup.
        $idLain = $daftar->pluck('pembayar_id')
            ->merge($lunas->pluck('dari_id'))->merge($lunas->pluck('ke_id'))
            ->unique()->diff(array_keys($anggota));
        $namaLain = Pengguna::whereIn('id', $idLain)->pluck('nama', 'id')->all();

        $pembagian = PembagianBiaya::hitung(
            $anggota,
            $daftar->map(fn ($p) => ['pembayar_id' => $p->pembayar_id, 'jumlah' => $p->jumlah])->all(),
            $namaLain,
            $lunas->map(fn ($l) => ['dari_id' => $l->dari_id, 'ke_id' => $l->ke_id, 'jumlah' => $l->jumlah])->all(),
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
            'pelunasan' => $lunas->map(fn (PelunasanRencana $l) => [
                'id' => $l->id,
                'dari' => ['pengguna_id' => $l->dari_id, 'nama' => $l->dari?->nama],
                'ke' => ['pengguna_id' => $l->ke_id, 'nama' => $l->ke?->nama],
                'jumlah' => $l->jumlah,
                'dibuat' => $l->dibuat?->toIso8601String(),
                'bisa_dibatalkan' => $this->bolehBatalLunas($rencana, $l, $saya),
            ])->values(),
        ];
    }
}
