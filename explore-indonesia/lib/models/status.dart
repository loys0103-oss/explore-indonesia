/// Daftar status yang dipakai pemesanan, pembayaran, dan e-tiket.
///
/// "enum" = daftar pilihan yang sudah pasti. Seperti lampu lalu lintas:
/// hanya boleh merah, kuning, atau hijau, tidak ada warna lain.
/// Dengan enum, kita tidak mungkin salah ketik status (misal "lunass").
library;

/// Status pembayaran. ATURAN PENTING: tiket hanya boleh dianggap "lunas"
/// kalau statusnya [StatusPembayaran.berhasil].
enum StatusPembayaran {
  menunggu('menunggu', 'Menunggu Pembayaran'),
  berhasil('berhasil', 'Lunas'),
  gagal('gagal', 'Gagal'),
  kedaluwarsa('kedaluwarsa', 'Kedaluwarsa');

  const StatusPembayaran(this.kode, this.label);

  /// Kode yang disimpan di database (kolom `status` tabel pembayaran).
  final String kode;

  /// Tulisan yang ditampilkan ke pengguna.
  final String label;

  static StatusPembayaran dariKode(String? kode) => values.firstWhere(
    (s) => s.kode == kode,
    orElse: () => StatusPembayaran.menunggu,
  );
}

/// Status pemesanan secara keseluruhan.
enum StatusPemesanan {
  menungguPembayaran('menunggu_pembayaran', 'Menunggu Pembayaran'),
  aktif('aktif', 'Siap Digunakan'),
  selesai('selesai', 'Selesai'),
  dibatalkan('dibatalkan', 'Dibatalkan'),

  /// Tidak dibayar sampai hari kunjungan lewat (ditandai otomatis).
  gagal('gagal', 'Gagal');

  const StatusPemesanan(this.kode, this.label);
  final String kode;
  final String label;

  /// true = tampil di tab Aktif; false = tab Riwayat.
  bool get masihAktif => this == menungguPembayaran || this == aktif;

  static StatusPemesanan dariKode(String? kode) => values.firstWhere(
    (s) => s.kode == kode,
    orElse: () => StatusPemesanan.menungguPembayaran,
  );
}

/// Status e-tiket (sudah dipakai masuk atau belum).
enum StatusTiket {
  belumDigunakan('belum_digunakan', 'Belum Digunakan'),
  sudahDigunakan('sudah_digunakan', 'Sudah Digunakan'),
  hangus('hangus', 'Hangus');

  const StatusTiket(this.kode, this.label);
  final String kode;
  final String label;

  static StatusTiket dariKode(String? kode) => values.firstWhere(
    (s) => s.kode == kode,
    orElse: () => StatusTiket.belumDigunakan,
  );
}
