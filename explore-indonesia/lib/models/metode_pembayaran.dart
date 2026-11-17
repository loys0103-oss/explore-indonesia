/// Kelompok metode pembayaran (untuk pengelompokan di layar).
enum KelompokMetode {
  virtualAccount('Virtual Account'),
  instan('QRIS'),
  eWallet('Dompet Digital'),
  diLokasi('Bayar di Lokasi');

  const KelompokMetode(this.label);
  final String label;
}

/// Satu metode pembayaran, misal "BCA Virtual Account" atau "GoPay".
///
/// Nanti daftar metode bisa diambil dari API Laravel (yang terhubung ke
/// payment gateway). Kode [kode] adalah yang disimpan di tabel pembayaran.
class MetodePembayaran {
  const MetodePembayaran({
    required this.kode,
    required this.nama,
    required this.singkatan,
    required this.keterangan,
    required this.kelompok,
    this.prefiksVa,
    this.namaEn,
    this.keteranganEn,
    this.idServer,
    this.biaya = 0,
  });

  /// id baris di tabel `pembayaran` Laravel (null = data contoh lokal).
  /// Dikirim ke server saat membuat pesanan.
  final int? idServer;

  /// Biaya admin metode ini (rupiah, kolom `biaya`). Ikut dihitung server
  /// ke total pesanan.
  final int biaya;

  final String kode; // misal "bca_va"
  final String nama; // "BCA Virtual Account"
  final String singkatan; // tulisan di kotak logo, misal "BCA"
  final String keterangan; // "m-BCA, KlikBCA & ATM"
  final KelompokMetode kelompok;

  /// Awalan nomor VA SIMULASI (hanya untuk Virtual Account).
  final String? prefiksVa;

  // ---- Terjemahan English dari server (opsional) ----
  // Diisi API Laravel kalau tersedia (kolom *_en). Kalau kosong, aplikasi
  // menampilkan teks asli Bahasa Indonesia + catatan fallback.
  final String? namaEn;
  final String? keteranganEn;

  bool get diLokasi => kelompok == KelompokMetode.diLokasi;
}
