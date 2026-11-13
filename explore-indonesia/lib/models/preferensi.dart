/// Pilihan bahasa tampilan.
enum Bahasa {
  indonesia('id', 'Bahasa Indonesia', 'ID', 'Bawaan (Default)'),
  inggris('en', 'English', 'EN', 'English (US)');

  const Bahasa(this.kode, this.nama, this.singkatan, this.keterangan);
  final String kode;
  final String nama;
  final String singkatan;
  final String keterangan;

  static Bahasa dariKode(String? kode) =>
      values.firstWhere((b) => b.kode == kode, orElse: () => Bahasa.indonesia);
}

/// Pilihan mata uang TAMPILAN.
///
/// PENTING: pembayaran selalu diproses dalam Rupiah. Mata uang lain hanya
/// untuk perkiraan harga wisata. Nilai transaksi (pesanan, pembayaran,
/// riwayat) tetap ditulis dalam Rupiah, tidak pernah diubah.
enum MataUang {
  idr('IDR', 'IDR — Rupiah Indonesia', 'Rp'),
  usd('USD', 'USD — Dolar Amerika Serikat', r'$');

  const MataUang(this.kode, this.nama, this.simbol);
  final String kode;
  final String nama;
  final String simbol;

  static MataUang dariKode(String? kode) =>
      values.firstWhere((m) => m.kode == kode, orElse: () => MataUang.idr);
}
