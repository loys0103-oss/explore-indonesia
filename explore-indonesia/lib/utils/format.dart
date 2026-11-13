import 'package:intl/intl.dart';

import '../data/preferensi_repository.dart';
import '../models/preferensi.dart';
import 'bahasa.dart';

/// Alat bantu untuk mengubah angka/tanggal menjadi tulisan yang enak dibaca.
///
/// Contoh: 350000 -> "Rp 350.000".
class Format {
  static final _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final _angka = NumberFormat.decimalPattern('id_ID');

  static final _usd = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'US$',
    decimalDigits: 2,
  );

  /// 350000 -> "Rp 350.000"
  /// Dipakai untuk SEMUA nilai transaksi (pesanan, pembayaran, riwayat),
  /// apa pun mata uang tampilan yang dipilih.
  static String rupiah(num nilai) => _rupiah.format(nilai);

  /// Harga WISATA sesuai mata uang tampilan pilihan pengguna.
  /// IDR -> "Rp 350.000"; USD -> "≈ US$21.88" (perkiraan, kurs tetap).
  /// Jangan dipakai untuk nilai transaksi; pakai [rupiah].
  static String harga(num nilaiRupiah) {
    if (PreferensiRepository.instance.mataUang == MataUang.usd) {
      final usd = nilaiRupiah / PreferensiRepository.rupiahPerUsd;
      return '≈ ${_usd.format(usd)}';
    }
    return _rupiah.format(nilaiRupiah);
  }

  /// 1240 -> "1.240"
  static String angka(num nilai) => _angka.format(nilai);

  // Tanggal mengikuti bahasa tampilan ("Sabtu, 17 Mei 2025" atau
  // "Saturday, 17 May 2025"). [locale] bisa diisi untuk memaksa bahasa
  // tertentu (dipakai notifikasi yang disimpan dalam dua bahasa).
  // Butuh initializeDateFormatting yang dipanggil di main.dart.

  /// "Sabtu, 17 Mei 2025"
  static String tanggal(DateTime t, {String? locale}) =>
      DateFormat('EEEE, d MMMM yyyy', locale ?? localeTanggal).format(t);

  /// "17 Mei 2025"
  static String tanggalPendek(DateTime t, {String? locale}) =>
      DateFormat('d MMM yyyy', locale ?? localeTanggal).format(t);

  /// "17 Mei 2025, 14.35"
  static String tanggalJam(DateTime t, {String? locale}) =>
      DateFormat('d MMM yyyy, HH.mm', locale ?? localeTanggal).format(t);

  /// Nama hari pendek: "Sab"
  static String hariPendek(DateTime t) =>
      DateFormat('EEE', localeTanggal).format(t);

  /// Nama bulan pendek: "Mei"
  static String bulanPendek(DateTime t) =>
      DateFormat('MMM', localeTanggal).format(t);

  /// Sisa waktu "00:59:12" (jam:menit:detik).
  static String hitungMundur(Duration d) {
    if (d.isNegative) return '00:00:00';
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.inHours)}:${dua(d.inMinutes % 60)}:${dua(d.inSeconds % 60)}';
  }

  /// 1240 -> "1,2rb" (untuk jumlah ulasan yang ringkas, seperti di desain "(1.2k)")
  static String angkaRingkas(int nilai) {
    if (nilai >= 1000) {
      final ribu = nilai / 1000;
      return '${ribu.toStringAsFixed(1).replaceAll('.', ',')}rb';
    }
    return '$nilai';
  }
}
