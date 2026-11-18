<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Destinasi;
use App\Models\Pembayaran;
use App\Models\Pemesanan;
use App\Models\Promo;
use App\Models\Ulasan;
use Carbon\Carbon;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Pemesanan oleh wisatawan yang sedang login (Langkah 7).
 * Semua alamat di sini butuh token (auth:sanctum).
 *
 * PENTING: harga, diskon, biaya admin, dan total SELALU dihitung di sini
 * (server). Angka yang dikirim aplikasi tidak pernah dipercaya.
 *
 *   total = hargaSatuan × jumlah − diskon + biayaAdmin
 *   hargaSatuan = harga destinasi (kolom destinasi.harga)
 *   diskon      = persen promo × (hargaSatuan × jumlah), dibulatkan ke bawah
 *   biayaAdmin  = biaya metode pembayaran (kolom pembayaran.biaya)
 */
class PesananSayaController extends Controller
{
    /** Zona waktu Indonesia bagian barat, untuk menentukan "hari ini". */
    private const ZONA = 'Asia/Jakarta';

    /** Batas jumlah orang dalam satu pesanan. */
    private const MAKS_ORANG = 20;

    /** Pesanan paling jauh 180 hari ke depan (sama dengan pilihan tanggal di Flutter). */
    private const MAKS_HARI = 180;

    private const PESAN = [
        'destinasi_id.required' => 'Destinasi wajib dipilih.',
        'destinasi_id.exists' => 'Destinasi ini sudah tidak ada.',
        'jumlah.required' => 'Jumlah orang wajib diisi.',
        'jumlah.min' => 'Minimal 1 orang.',
        'jumlah.max' => 'Maksimal '.self::MAKS_ORANG.' orang dalam satu pesanan.',
        'metode_id.required' => 'Pilih metode pembayaran terlebih dahulu.',
        'metode_id.exists' => 'Metode pembayaran ini sudah tidak ada.',
        'tanggal.required' => 'Tanggal kunjungan wajib dipilih.',
        'tanggal.date_format' => 'Format tanggal kunjungan belum benar.',
        'nama.required' => 'Nama pemesan wajib diisi.',
        'nama.min' => 'Nama pemesan minimal 3 huruf.',
        'hp.required' => 'Nomor telepon wajib diisi.',
    ];

    /**
     * POST /api/akun/pemesanan/hitung
     * Isi: destinasi_id, jumlah, metode_id, kode_promo (boleh kosong).
     * Hanya MENGHITUNG (tidak menyimpan apa pun), untuk ditampilkan di layar
     * Konfirmasi sebelum pesanan dibuat. Kalau kode promo tidak bisa dipakai,
     * total dihitung tanpa promo dan alasannya ada di "promoGalat".
     */
    public function hitung(Request $request)
    {
        $data = $request->validate($this->aturanDasar(), self::PESAN);
        [$destinasi, $metode] = $this->ambilDestinasiDanMetode($data);

        $promo = null;
        $promoGalat = null;
        $kode = $this->rapikanKode($data['kode_promo'] ?? null);
        if ($kode !== null) {
            $promoGalat = $this->alasanPromoDitolak($promo = Promo::whereRaw('upper(kode) = ?', [$kode])->first());
            if ($promoGalat !== null) {
                $promo = null;
            }
        }

        return response()->json([
            ...$this->rincian($destinasi, (int) $data['jumlah'], $metode, $promo),
            'promoGalat' => $promoGalat,
        ]);
    }

    /**
     * POST /api/akun/pemesanan
     * Isi: destinasi_id, tanggal (YYYY-MM-DD), jumlah, metode_id,
     *      kode_promo (boleh kosong), nama, hp.
     * Email pemesan selalu diambil dari akun yang login.
     * Pesanan baru berstatus "Menunggu Pembayaran" dan langsung tampil di
     * menu Pemesanan admin. Kalau promo dipakai, "terpakai" promo bertambah 1.
     */
    public function store(Request $request)
    {
        $hariIni = Carbon::now(self::ZONA)->startOfDay();
        $data = $request->validate([
            ...$this->aturanDasar(),
            'tanggal' => ['required', 'date_format:Y-m-d'],
            'nama' => ['required', 'string', 'min:3', 'max:255'],
            'hp' => AkunController::aturanHp(),
        ], self::PESAN);

        $tanggal = Carbon::createFromFormat('Y-m-d', $data['tanggal'], self::ZONA)->startOfDay();
        if ($tanggal->lt($hariIni)) {
            throw ValidationException::withMessages(['tanggal' => 'Tanggal kunjungan tidak boleh di masa lalu.']);
        }
        if ($tanggal->gt($hariIni->copy()->addDays(self::MAKS_HARI))) {
            throw ValidationException::withMessages(['tanggal' => 'Tanggal kunjungan paling lambat '.self::MAKS_HARI.' hari dari hari ini.']);
        }

        [$destinasi, $metode] = $this->ambilDestinasiDanMetode($data);
        $pengguna = $request->user();
        $kode = $this->rapikanKode($data['kode_promo'] ?? null);

        // Transaksi: promo dikunci (lockForUpdate) selama pesanan dibuat,
        // supaya dua orang yang memakai promo terakhir bersamaan tidak
        // sama-sama lolos. Kalau ada yang gagal, semua dibatalkan.
        $pesanan = DB::transaction(function () use ($data, $destinasi, $metode, $pengguna, $kode, $tanggal) {
            $promo = null;
            if ($kode !== null) {
                $promo = Promo::whereRaw('upper(kode) = ?', [$kode])->lockForUpdate()->first();
                $alasan = $this->alasanPromoDitolak($promo);
                if ($alasan !== null) {
                    throw ValidationException::withMessages(['kode_promo' => $alasan]);
                }
                $promo->increment('terpakai');
            }

            $r = $this->rincian($destinasi, (int) $data['jumlah'], $metode, $promo);

            return Pemesanan::create([
                'kode' => $this->kodeBaru(),
                'pengguna_id' => $pengguna->id,
                'nama' => trim($data['nama']),
                'email' => $pengguna->email,
                'hp' => trim($data['hp']),
                'destinasi' => $destinasi->nama,
                'tglPesan' => Carbon::now(self::ZONA)->toDateString(),
                'tglKunjung' => $tanggal->copy()->locale('id')->translatedFormat('j F Y'),
                'tanggalKunjungan' => $tanggal->toDateString(),
                'jumlah' => $r['jumlah'],
                'hargaSatuan' => $r['hargaSatuan'],
                'kodePromo' => $r['kodePromo'],
                'diskon' => $r['diskon'],
                'biayaAdmin' => $r['biayaAdmin'],
                'total' => $r['total'],
                'metode' => $metode->nama,
                'status' => 'Menunggu Pembayaran',
            ]);
        });

        return response()->json($this->bentukPesanan($pesanan->fresh(), $destinasi), 201);
    }

    /**
     * GET /api/akun/pemesanan
     * Semua pesanan milik pengguna yang login, terbaru dulu.
     * (Pesanan Saya / riwayat di aplikasi.)
     */
    public function index(Request $request)
    {
        $daftar = $this->milik($request)
            ->orderByDesc('tglPesan')
            ->orderByDesc('id')
            ->get();
        // id destinasi & ulasan diambil sekaligus (bukan satu per satu per pesanan).
        $idPerNama = Destinasi::whereIn('nama', $daftar->pluck('destinasi')->unique())->pluck('id', 'nama');
        $ulasanPerPesanan = Ulasan::whereIn('pemesanan_id', $daftar->pluck('id'))->get()->keyBy('pemesanan_id');

        return $daftar->map(fn (Pemesanan $p) => [
            ...$p->toArray(),
            'destinasi_id' => $idPerNama[$p->destinasi] ?? null,
            'subtotal' => (int) $p->hargaSatuan * $p->jumlah,
            'ulasan' => $this->bentukUlasan($ulasanPerPesanan[$p->id] ?? null),
        ]);
    }

    /**
     * GET /api/akun/pemesanan/{id}/etiket
     * E-tiket hanya diberikan untuk pesanan "Dikonfirmasi" (masih berlaku)
     * atau "Selesai" (sudah dipakai). Status lain -> 422.
     */
    public function etiket(Request $request, int $id)
    {
        $p = $this->milik($request)->findOrFail($id);
        if (! in_array($p->status, ['Dikonfirmasi', 'Selesai'], true)) {
            throw ValidationException::withMessages([
                'status' => 'E-tiket belum tersedia. E-tiket terbit setelah pembayaran dikonfirmasi admin (status sekarang: '.$p->status.').',
            ]);
        }

        return response()->json([
            'kode' => $p->kode,
            'destinasi' => $p->destinasi,
            'tglKunjung' => $p->tglKunjung,
            'tanggalKunjungan' => $p->tanggalKunjungan?->toDateString(),
            'jumlah' => $p->jumlah,
            'nama' => $p->nama,
            'status' => $p->status,
            'berlaku' => $p->status === 'Dikonfirmasi',
            // Isi kode QR (bukan tiket resmi; dipindai petugas = kode booking).
            'isiQr' => 'EXPLORE-INDONESIA|'.$p->kode.'|'.$p->id,
        ]);
    }

    /**
     * POST /api/akun/pemesanan/{id}/ulasan   isi: {rating (1–5), komentar}
     * Hanya untuk pesanan "Selesai", satu kali per pesanan. Ulasan masuk ke
     * menu Ulasan admin dengan status "Disembunyikan" dan baru tampil di
     * aplikasi setelah admin menekan Tampilkan (moderasi).
     */
    public function ulas(Request $request, int $id)
    {
        $data = $request->validate([
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'komentar' => ['required', 'string', 'min:10', 'max:1000'],
        ], [
            'rating.required' => 'Pilih rating 1 sampai 5 bintang.',
            'rating.min' => 'Pilih rating 1 sampai 5 bintang.',
            'rating.max' => 'Pilih rating 1 sampai 5 bintang.',
            'komentar.required' => 'Tulis ulasanmu terlebih dahulu.',
            'komentar.min' => 'Ulasan minimal 10 huruf.',
            'komentar.max' => 'Ulasan maksimal 1000 huruf.',
        ]);

        $p = $this->milik($request)->findOrFail($id);
        if ($p->status !== 'Selesai') {
            throw ValidationException::withMessages([
                'status' => 'Ulasan bisa ditulis setelah kunjungan ditandai Selesai oleh admin.',
            ]);
        }
        if (Ulasan::where('pemesanan_id', $p->id)->exists()) {
            throw ValidationException::withMessages([
                'ulasan' => 'Pesanan ini sudah kamu ulas.',
            ]);
        }

        try {
            Ulasan::create([
                'nama' => $request->user()->nama,
                'destinasi' => $p->destinasi,
                'rating' => $data['rating'],
                'komentar' => trim($data['komentar']),
                'tanggal' => Carbon::now(self::ZONA)->toDateString(),
                'status' => 'Disembunyikan',
                'pengguna_id' => $request->user()->id,
                'pemesanan_id' => $p->id,
            ]);
        } catch (UniqueConstraintViolationException) {
            // Dua kiriman bersamaan: yang kedua ditolak oleh kolom unik.
            throw ValidationException::withMessages(['ulasan' => 'Pesanan ini sudah kamu ulas.']);
        }

        return response()->json($this->bentukPesanan($p->fresh()), 201);
    }

    /**
     * GET /api/akun/pemesanan/{id}
     * Satu pesanan. Pesanan milik orang lain dijawab 404 (seolah tidak ada).
     */
    public function show(Request $request, int $id)
    {
        return response()->json($this->bentukPesanan($this->milik($request)->findOrFail($id)));
    }

    /**
     * POST /api/akun/pemesanan/{id}/bayar
     * Tombol "Saya sudah bayar": status "Menunggu Pembayaran" menjadi
     * "Menunggu Konfirmasi". Setelah itu admin yang menekan Konfirmasi
     * (status jadi "Dikonfirmasi") atau Tolak (jadi "Dibatalkan").
     */
    public function bayar(Request $request, int $id)
    {
        $pesanan = DB::transaction(function () use ($request, $id) {
            // Dikunci supaya dua klik bersamaan tidak sama-sama diproses.
            $p = $this->milik($request)->lockForUpdate()->findOrFail($id);
            if ($p->status !== 'Menunggu Pembayaran') {
                throw ValidationException::withMessages([
                    'status' => 'Pesanan ini berstatus "'.$p->status.'", jadi tidak bisa ditandai sudah dibayar.',
                ]);
            }
            $p->update(['status' => 'Menunggu Konfirmasi']);

            return $p;
        });

        return response()->json($this->bentukPesanan($pesanan->fresh()));
    }

    // ------------------------------------------------------------ bantuan

    /**
     * Pesanan milik pengguna yang login: pengguna_id-nya cocok, ATAU pesanan
     * lama (dari seeder/admin, pengguna_id kosong) yang emailnya sama dengan
     * email akun.
     */
    private function milik(Request $request)
    {
        $pengguna = $request->user();

        return Pemesanan::query()->where(function ($q) use ($pengguna) {
            $q->where('pengguna_id', $pengguna->id)
                ->orWhere(function ($q) use ($pengguna) {
                    $q->whereNull('pengguna_id')
                        ->whereRaw('lower(email) = ?', [mb_strtolower($pengguna->email)]);
                });
        });
    }

    private function aturanDasar(): array
    {
        return [
            'destinasi_id' => ['required', 'integer', 'exists:destinasi,id'],
            'jumlah' => ['required', 'integer', 'min:1', 'max:'.self::MAKS_ORANG],
            'metode_id' => ['required', 'integer', 'exists:pembayaran,id'],
            'kode_promo' => ['nullable', 'string', 'max:50'],
        ];
    }

    /** Destinasi harus Aktif, metode pembayaran harus aktif (saklar di admin). */
    private function ambilDestinasiDanMetode(array $data): array
    {
        $destinasi = Destinasi::find($data['destinasi_id']);
        if ($destinasi->status !== 'Aktif') {
            throw ValidationException::withMessages(['destinasi_id' => 'Destinasi ini sedang tidak bisa dipesan.']);
        }
        $metode = Pembayaran::find($data['metode_id']);
        if (! $metode->aktif) {
            throw ValidationException::withMessages(['metode_id' => 'Metode pembayaran ini sedang tidak tersedia. Pilih metode lain.']);
        }

        return [$destinasi, $metode];
    }

    private function rapikanKode(?string $kode): ?string
    {
        $kode = strtoupper(preg_replace('/\s+/', '', (string) $kode));

        return $kode === '' ? null : $kode;
    }

    /**
     * null = promo boleh dipakai. Selain itu = alasan ditolak (siap tampil).
     * Syarat: ada, aktif, belum lewat tanggal berlaku, kuota belum habis.
     */
    private function alasanPromoDitolak(?Promo $promo): ?string
    {
        if (! $promo) {
            return 'Kode promo tidak ditemukan.';
        }
        if (! $promo->aktif) {
            return 'Kode promo '.$promo->kode.' sedang tidak aktif.';
        }
        $hariIni = Carbon::now(self::ZONA)->toDateString();
        if ($promo->berlaku !== null && $promo->berlaku->toDateString() < $hariIni) {
            return 'Kode promo '.$promo->kode.' sudah berakhir (berlaku sampai '
                .$promo->berlaku->copy()->locale('id')->translatedFormat('j F Y').').';
        }
        if ($promo->terpakai >= $promo->kuota) {
            return 'Kuota kode promo '.$promo->kode.' sudah habis.';
        }

        return null;
    }

    /** Rincian harga. Satu-satunya tempat total dihitung. */
    private function rincian(Destinasi $destinasi, int $jumlah, Pembayaran $metode, ?Promo $promo): array
    {
        $hargaSatuan = (int) $destinasi->harga;
        $subtotal = $hargaSatuan * $jumlah;
        $persen = $promo ? max(0, min(100, (int) $promo->diskon)) : 0;
        $diskon = intdiv($subtotal * $persen, 100);
        $biayaAdmin = (int) ($metode->biaya ?? 0);

        return [
            'hargaSatuan' => $hargaSatuan,
            'jumlah' => $jumlah,
            'subtotal' => $subtotal,
            'kodePromo' => $promo?->kode,
            'persenDiskon' => $persen,
            'diskon' => $diskon,
            'metode' => $metode->nama,
            'biayaAdmin' => $biayaAdmin,
            'total' => $subtotal - $diskon + $biayaAdmin,
        ];
    }

    /** Kode booking unik, contoh '#EXP-2026-483920' (mirip data contoh admin). */
    private function kodeBaru(): string
    {
        do {
            $kode = '#EXP-'.Carbon::now(self::ZONA)->year.'-'.str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        } while (Pemesanan::where('kode', $kode)->exists());

        return $kode;
    }

    /** Bentuk jawaban untuk aplikasi: baris pesanan + id destinasi. */
    private function bentukPesanan(Pemesanan $p, ?Destinasi $destinasi = null): array
    {
        $destinasi ??= Destinasi::where('nama', $p->destinasi)->first();

        return [
            ...$p->toArray(),
            'destinasi_id' => $destinasi?->id,
            'subtotal' => (int) $p->hargaSatuan * $p->jumlah,
            'ulasan' => $this->bentukUlasan(Ulasan::where('pemesanan_id', $p->id)->first()),
        ];
    }

    /** Ulasan milik pesanan ini (null = belum diulas). */
    private function bentukUlasan(?Ulasan $u): ?array
    {
        return $u?->only(['id', 'rating', 'komentar', 'tanggal', 'status']);
    }
}
