import 'tiket.dart';
import 'wisata.dart';

/// "Keranjang" pemesanan yang BELUM dikirim ke server.
///
/// Dibuat di halaman Booking, ditampilkan di halaman Konfirmasi, lalu
/// diserahkan ke PemesananRepository.buatPemesanan(). Setelah itu barulah
/// pesanan punya kode booking.
class DrafPemesanan {
  const DrafPemesanan({
    required this.wisata,
    required this.tanggalKunjungan,
    required this.jumlahPerTiket,
    required this.daftarTiket,
    required this.namaPemesan,
    required this.emailPemesan,
    required this.teleponPemesan,
    required this.biayaLayanan,
  });

  final Wisata wisata;
  final DateTime tanggalKunjungan;
  final Map<int, int> jumlahPerTiket; // id tiket -> jumlah
  final List<Tiket> daftarTiket;
  final String namaPemesan;
  final String emailPemesan;
  final String teleponPemesan;
  final int biayaLayanan;

  /// Tiket yang jumlahnya lebih dari 0, beserta jumlahnya.
  List<(Tiket, int)> get tiketDipilih => [
    for (final t in daftarTiket)
      if ((jumlahPerTiket[t.id] ?? 0) > 0) (t, jumlahPerTiket[t.id]!),
  ];

  int get jumlahTiket => tiketDipilih.fold(0, (s, e) => s + e.$2);

  int get subtotal => tiketDipilih.fold(0, (s, e) => s + e.$1.harga * e.$2);

  int get total => subtotal + biayaLayanan;
}
