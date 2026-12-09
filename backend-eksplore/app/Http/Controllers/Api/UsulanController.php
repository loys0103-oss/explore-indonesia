<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Destinasi;
use App\Models\Rencana;
use App\Models\SuaraUsulan;
use App\Models\UsulanDestinasi;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

/**
 * Rencana Liburan Bersama — Langkah 3: usulan destinasi & voting.
 *
 * Semua alamat butuh token WISATAWAN dan hanya untuk ANGGOTA grup
 * (bukan anggota -> 404, lihat Rencana::untukAnggota).
 *
 * Aturan voting:
 * - Setiap anggota boleh memilih BEBERAPA usulan (seperti "suka"),
 *   tetapi hanya SATU suara per usulan.
 * - Pengusul tidak otomatis memilih usulannya sendiri.
 * - Daftar usulan diurutkan dari suara terbanyak, jadi urutan pertama
 *   adalah destinasi yang sedang unggul.
 *
 * Tetapkan destinasi (keputusan final):
 * - Hanya PEMBUAT rencana yang bisa menetapkan satu usulan sebagai
 *   destinasi terpilih. Setelah itu voting DITUTUP: tidak bisa memberi /
 *   membatalkan suara, mengusulkan, atau menghapus usulan.
 * - Pembuat bisa "Buka Voting Lagi" kalau grup berubah pikiran.
 * - Usulan yang terpilih selalu ditaruh paling atas di daftar.
 */
class UsulanController extends Controller
{
    /**
     * GET /api/akun/rencana/{id}/usulan
     * Semua usulan di grup ini, suara terbanyak dulu.
     */
    public function index(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);

        return $this->daftar($rencana, $saya);
    }

    /**
     * POST /api/akun/rencana/{id}/usulan   isi: {destinasi_id, catatan?}
     * Mengusulkan destinasi. Destinasi yang sama tidak bisa diusulkan dua kali.
     */
    public function store(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $this->wajibTerbuka($rencana);

        $data = $request->validate([
            'destinasi_id' => ['required', 'integer'],
            'catatan' => ['nullable', 'string', 'max:200'],
        ], [
            'destinasi_id.required' => 'Destinasi wajib dipilih.',
            'catatan.max' => 'Catatan maksimal 200 huruf.',
        ]);

        // Hanya destinasi Aktif (yang tampil di aplikasi) yang bisa diusulkan.
        $destinasi = Destinasi::where('id', $data['destinasi_id'])->where('status', 'Aktif')->first();
        if (! $destinasi) {
            throw ValidationException::withMessages(['destinasi_id' => 'Destinasi ini sudah tidak tersedia.']);
        }
        if ($rencana->usulan()->where('destinasi_id', $destinasi->id)->exists()) {
            throw ValidationException::withMessages([
                'destinasi_id' => "{$destinasi->nama} sudah diusulkan di rencana ini. Beri suara saja.",
            ]);
        }

        $usulan = $rencana->usulan()->create([
            'destinasi_id' => $destinasi->id,
            'pengusul_id' => $saya,
            'catatan' => filled($data['catatan'] ?? null) ? trim($data['catatan']) : null,
        ]);

        return response()->json($this->satu($rencana, $usulan->fresh(), $saya), 201);
    }

    /**
     * DELETE /api/akun/rencana/{id}/usulan/{usulanId}
     * Menghapus usulan (beserta suaranya). Hanya pengusul atau pembuat grup.
     */
    public function destroy(Request $request, int $id, int $usulanId)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $usulan = $this->usulanDi($rencana, $usulanId);
        $this->wajibTerbuka($rencana);

        if ($usulan->pengusul_id !== $saya && $rencana->pembuat_id !== $saya) {
            abort(response()->json([
                'message' => 'Hanya pengusul atau pembuat rencana yang bisa menghapus usulan ini.',
            ], 403));
        }

        $usulan->delete();

        return response()->json(['pesan' => 'Usulan dihapus.']);
    }

    /**
     * POST /api/akun/rencana/{id}/usulan/{usulanId}/suara
     * Memberi suara. Kalau sudah memilih, tidak dobel (tetap berhasil).
     */
    public function pilih(Request $request, int $id, int $usulanId)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $usulan = $this->usulanDi($rencana, $usulanId);
        $this->wajibTerbuka($rencana);

        SuaraUsulan::firstOrCreate(['usulan_id' => $usulan->id, 'pengguna_id' => $saya]);

        return $this->satu($rencana, $usulan, $saya);
    }

    /**
     * DELETE /api/akun/rencana/{id}/usulan/{usulanId}/suara
     * Membatalkan suara saya. Kalau memang belum memilih, tetap berhasil.
     */
    public function batalPilih(Request $request, int $id, int $usulanId)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $usulan = $this->usulanDi($rencana, $usulanId);
        $this->wajibTerbuka($rencana);

        $usulan->suara()->where('pengguna_id', $saya)->delete();

        return $this->satu($rencana, $usulan, $saya);
    }

    /**
     * POST /api/akun/rencana/{id}/usulan/{usulanId}/tetapkan
     * Menetapkan usulan ini sebagai destinasi final & menutup voting.
     * Hanya pembuat rencana. Boleh dipanggil lagi untuk mengganti pilihan.
     * Jawaban: daftar usulan terbaru (yang terpilih paling atas).
     */
    public function tetapkan(Request $request, int $id, int $usulanId)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $usulan = $this->usulanDi($rencana, $usulanId);
        $this->wajibPembuat($rencana, $saya, 'Hanya pembuat rencana yang bisa menetapkan destinasi.');

        $rencana->update(['usulan_terpilih_id' => $usulan->id, 'ditetapkan' => now()]);

        return $this->daftar($rencana, $saya);
    }

    /**
     * DELETE /api/akun/rencana/{id}/tetapkan
     * Membuka voting lagi (destinasi final dikosongkan). Hanya pembuat rencana.
     */
    public function bukaLagi(Request $request, int $id)
    {
        $saya = $request->user()->id;
        $rencana = Rencana::untukAnggota($id, $saya);
        $this->wajibPembuat($rencana, $saya, 'Hanya pembuat rencana yang bisa membuka voting lagi.');

        $rencana->update(['usulan_terpilih_id' => null, 'ditetapkan' => null]);

        return $this->daftar($rencana, $saya);
    }

    // ================================================================ bantuan

    private function wajibPembuat(Rencana $rencana, int $saya, string $pesan): void
    {
        if ($rencana->pembuat_id !== $saya) {
            abort(response()->json(['message' => $pesan], 403));
        }
    }

    /** Setelah destinasi ditetapkan, usulan & suara tidak boleh diubah. */
    private function wajibTerbuka(Rencana $rencana): void
    {
        if ($rencana->votingDitutup()) {
            abort(response()->json([
                'message' => 'Voting sudah ditutup karena destinasi sudah ditetapkan. Pembuat rencana bisa membuka voting lagi.',
            ], 409));
        }
    }

    /** Usulan harus milik rencana ini; kalau tidak, 404. */
    private function usulanDi(Rencana $rencana, int $usulanId): UsulanDestinasi
    {
        $usulan = $rencana->usulan()->find($usulanId);
        if (! $usulan) {
            abort(response()->json(['message' => 'Usulan tidak ditemukan.'], 404));
        }

        return $usulan;
    }

    /**
     * Semua usulan satu rencana: yang TERPILIH paling atas, lalu suara
     * terbanyak, lalu yang lebih lama.
     */
    private function daftar(Rencana $rencana, int $saya)
    {
        return $rencana->usulan()
            ->with(['destinasi', 'pengusul:id,nama', 'suara.pengguna:id,nama'])
            ->withCount('suara')
            ->orderByRaw('case when id = ? then 0 else 1 end', [$rencana->usulan_terpilih_id ?? 0])
            ->orderByDesc('suara_count')
            ->orderBy('dibuat')
            ->orderBy('id')
            ->get()
            ->map(fn (UsulanDestinasi $u) => $this->bentuk($rencana, $u, $saya))
            ->values();
    }

    private function satu(Rencana $rencana, UsulanDestinasi $usulan, int $saya): array
    {
        return $this->bentuk(
            $rencana,
            $usulan->load(['destinasi', 'pengusul:id,nama', 'suara.pengguna:id,nama']),
            $saya,
        );
    }

    /**
     * Bentuk satu usulan untuk Flutter. Data destinasi dibuat ringkas
     * (cukup untuk kartu), nama pemilih ikut dikirim supaya anggota tahu
     * siapa saja yang sudah memilih.
     */
    private function bentuk(Rencana $rencana, UsulanDestinasi $u, int $saya): array
    {
        // Urut sesuai siapa yang memilih lebih dulu (id makin besar = makin baru).
        $pemilih = $u->suara->sortBy('id')->values();
        $d = $u->destinasi;

        return [
            'id' => $u->id,
            'destinasi' => $d ? [
                'id' => $d->id,
                'nama' => $d->nama,
                'provinsi' => $d->provinsi,
                'kategori' => $d->kategori,
                'harga' => (int) $d->harga,
                'rating' => (float) $d->rating,
                'foto' => $d->foto,
            ] : null,
            'pengusul' => ['pengguna_id' => $u->pengusul_id, 'nama' => $u->pengusul?->nama],
            'catatan' => $u->catatan,
            'jumlah_suara' => $pemilih->count(),
            'saya_memilih' => $pemilih->contains('pengguna_id', $saya),
            'pemilih' => $pemilih->map(fn (SuaraUsulan $s) => [
                'pengguna_id' => $s->pengguna_id,
                'nama' => $s->pengguna?->nama,
            ])->values(),
            'dibuat' => $u->dibuat?->toIso8601String(),
            // Destinasi final yang ditetapkan pembuat rencana.
            'terpilih' => $u->id === $rencana->usulan_terpilih_id,
            // Voting ditutup (ada destinasi yang sudah ditetapkan).
            'voting_ditutup' => $rencana->votingDitutup(),
        ];
    }
}
