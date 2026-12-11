<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AnggotaRencana;
use App\Models\Rencana;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Rencana Liburan Bersama — Langkah 2: grup & undangan.
 *
 * Semua alamat di sini butuh token WISATAWAN (lihat routes/api.php).
 * Id pengguna selalu diambil dari token, bukan dari isian aplikasi.
 *
 * Aturan akses:
 * - Isi grup hanya bisa dilihat ANGGOTA grup itu. Bukan anggota -> 404,
 *   supaya orang luar tidak tahu grupnya ada.
 * - Mengubah & menghapus grup hanya boleh oleh PEMBUAT.
 * - Orang lain bergabung lewat KODE UNDANGAN (tautan undangan dibuat oleh
 *   aplikasi Flutter dari kode ini, mis. .../#/gabung/K7P2QX9A).
 */
class RencanaController extends Controller
{
    private const PESAN = [
        'nama.required' => 'Nama rencana wajib diisi.',
        'nama.min' => 'Nama rencana minimal 3 huruf.',
        'nama.max' => 'Nama rencana maksimal 100 huruf.',
        'tanggal_mulai.date' => 'Tanggal mulai belum benar.',
        'tanggal_selesai.date' => 'Tanggal selesai belum benar.',
        'tanggal_selesai.after_or_equal' => 'Tanggal selesai tidak boleh sebelum tanggal mulai.',
        'kode.required' => 'Kode undangan wajib diisi.',
    ];

    private function aturan(): array
    {
        return [
            'nama' => ['required', 'string', 'min:3', 'max:100'],
            'tanggal_mulai' => ['nullable', 'date'],
            'tanggal_selesai' => ['nullable', 'date', 'after_or_equal:tanggal_mulai'],
        ];
    }

    /**
     * GET /api/akun/rencana
     * Semua grup yang saya ikuti, terbaru dulu.
     */
    public function index(Request $request)
    {
        $saya = $request->user()->id;

        $daftar = Rencana::query()
            ->whereHas('anggota', fn ($q) => $q->where('pengguna_id', $saya))
            ->withCount('anggota')
            ->orderByDesc('dibuat')
            ->orderByDesc('id')
            ->get();

        return $daftar->map(fn (Rencana $r) => $this->ringkas($r, $saya))->values();
    }

    /**
     * POST /api/akun/rencana   isi: {nama, tanggal_mulai?, tanggal_selesai?}
     * Membuat grup baru. Pembuat otomatis menjadi anggota pertama.
     */
    public function store(Request $request)
    {
        $data = $request->validate($this->aturan(), self::PESAN);
        $saya = $request->user()->id;

        $rencana = DB::transaction(function () use ($data, $saya) {
            $rencana = Rencana::create([
                'nama' => trim($data['nama']),
                'tanggal_mulai' => $data['tanggal_mulai'] ?? null,
                'tanggal_selesai' => $data['tanggal_selesai'] ?? null,
                'pembuat_id' => $saya,
            ]);
            $rencana->anggota()->create(['pengguna_id' => $saya, 'peran' => 'Pembuat']);

            return $rencana;
        });

        return response()->json($this->lengkap($rencana->fresh(), $saya), 201);
    }

    /**
     * GET /api/akun/rencana/{id}
     * Detail grup + daftar anggota. Hanya untuk anggota.
     */
    public function show(Request $request, int $id)
    {
        $saya = $request->user()->id;

        return $this->lengkap($this->milikAnggota($id, $saya), $saya);
    }

    /**
     * PUT /api/akun/rencana/{id}   isi: {nama, tanggal_mulai?, tanggal_selesai?}
     * Mengubah nama/tanggal. Hanya pembuat.
     */
    public function update(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = $this->milikAnggota($id, $saya);
        $this->wajibPembuat($rencana, $saya, 'Hanya pembuat rencana yang bisa mengubahnya.');

        $data = $request->validate($this->aturan(), self::PESAN);
        $rencana->update([
            'nama' => trim($data['nama']),
            'tanggal_mulai' => $data['tanggal_mulai'] ?? null,
            'tanggal_selesai' => $data['tanggal_selesai'] ?? null,
        ]);

        return $this->lengkap($rencana->fresh(), $saya);
    }

    /**
     * DELETE /api/akun/rencana/{id}
     * Menghapus grup beserta seluruh isinya. Hanya pembuat.
     */
    public function destroy(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = $this->milikAnggota($id, $saya);
        $this->wajibPembuat($rencana, $saya, 'Hanya pembuat rencana yang bisa menghapusnya.');

        $rencana->delete();

        return response()->json(['pesan' => 'Rencana dihapus.']);
    }

    /**
     * GET /api/akun/rencana/undangan/{kode}
     * Pratinjau undangan SEBELUM bergabung: nama grup, pembuat, jumlah
     * anggota, dan apakah saya sudah menjadi anggota.
     */
    public function lihatUndangan(Request $request, string $kode)
    {
        $rencana = $this->denganKode($kode);
        $saya = $request->user()->id;

        return [
            'id' => $rencana->id,
            'nama' => $rencana->nama,
            'tanggal_mulai' => $rencana->tanggal_mulai?->format('Y-m-d'),
            'tanggal_selesai' => $rencana->tanggal_selesai?->format('Y-m-d'),
            'pembuat' => $rencana->pembuat?->nama,
            'jumlah_anggota' => $rencana->anggota()->count(),
            'sudah_anggota' => $rencana->punyaAnggota($saya),
        ];
    }

    /**
     * POST /api/akun/rencana/gabung   isi: {kode}
     * Bergabung ke grup lewat kode undangan. Kalau sudah anggota, tidak
     * dobel (jawaban tetap berhasil, status 200 bukan 201).
     */
    public function gabung(Request $request)
    {
        $data = $request->validate(['kode' => ['required', 'string', 'max:16']], self::PESAN);
        $rencana = $this->denganKode($data['kode']);
        $saya = $request->user()->id;

        $anggota = AnggotaRencana::firstOrCreate(
            ['rencana_id' => $rencana->id, 'pengguna_id' => $saya],
            ['peran' => 'Anggota'],
        );

        return response()->json(
            $this->lengkap($rencana->fresh(), $saya),
            $anggota->wasRecentlyCreated ? 201 : 200,
        );
    }

    /**
     * POST /api/akun/rencana/{id}/keluar
     * Keluar dari grup. Pembuat tidak bisa keluar (hapus grupnya saja).
     */
    public function keluar(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = $this->milikAnggota($id, $saya);

        if ($rencana->pembuat_id === $saya) {
            abort(response()->json([
                'message' => 'Pembuat tidak bisa keluar dari rencananya sendiri. Hapus rencana jika tidak dipakai lagi.',
            ], 422));
        }

        $rencana->anggota()->where('pengguna_id', $saya)->delete();

        return response()->json(['pesan' => 'Kamu sudah keluar dari rencana ini.']);
    }

    // ================================================================ bantuan

    /** Ambil rencana yang saya ikuti; selain itu dianggap tidak ada (404). */
    private function milikAnggota(int $id, int $saya): Rencana
    {
        return Rencana::untukAnggota($id, $saya);
    }

    private function wajibPembuat(Rencana $rencana, int $saya, string $pesan): void
    {
        if ($rencana->pembuat_id !== $saya) {
            abort(response()->json(['message' => $pesan], 403));
        }
    }

    /** Cari rencana dari kode undangan (huruf besar/kecil & spasi diabaikan). */
    private function denganKode(string $kode): Rencana
    {
        $kode = strtoupper(preg_replace('/\s+/', '', $kode));
        $rencana = Rencana::where('kode_undangan', $kode)->first();
        if (! $rencana) {
            abort(response()->json(['message' => 'Kode undangan tidak ditemukan atau sudah tidak berlaku.'], 404));
        }

        return $rencana;
    }

    /** Bentuk ringkas untuk daftar grup. */
    private function ringkas(Rencana $r, int $saya): array
    {
        return [
            'id' => $r->id,
            'nama' => $r->nama,
            'tanggal_mulai' => $r->tanggal_mulai?->format('Y-m-d'),
            'tanggal_selesai' => $r->tanggal_selesai?->format('Y-m-d'),
            'kode_undangan' => $r->kode_undangan,
            'peran_saya' => $r->pembuat_id === $saya ? 'Pembuat' : 'Anggota',
            'jumlah_anggota' => $r->anggota_count ?? $r->anggota()->count(),
            'dibuat' => $r->dibuat?->toIso8601String(),
            // Destinasi final yang ditetapkan pembuat (kosong = voting masih dibuka).
            'destinasi_terpilih' => $r->usulanTerpilih?->destinasi?->nama,
        ];
    }

    /**
     * Bentuk lengkap untuk halaman detail: ringkas + daftar anggota.
     * Data anggota hanya id, nama, dan peran (email/HP tidak dibagikan).
     */
    private function lengkap(Rencana $r, int $saya): array
    {
        $anggota = $r->anggota()
            ->with('pengguna:id,nama')
            ->orderByRaw("case when peran = 'Pembuat' then 0 else 1 end")
            ->orderBy('bergabung')
            ->orderBy('id')
            ->get()
            ->map(fn (AnggotaRencana $a) => [
                'pengguna_id' => $a->pengguna_id,
                'nama' => $a->pengguna?->nama,
                'peran' => $a->peran,
                'bergabung' => $a->bergabung?->toIso8601String(),
            ])
            ->values();

        return array_merge($this->ringkas($r, $saya), [
            'jumlah_anggota' => $anggota->count(),
            'anggota' => $anggota,
        ]);
    }
}
