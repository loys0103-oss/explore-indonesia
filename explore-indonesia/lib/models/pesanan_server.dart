import '../models/wisata.dart';
import 'json_bantu.dart';

/// Isian halaman Booking yang BELUM dikirim ke server (Langkah 7).
/// Harga & total TIDAK ada di sini: server yang menghitung.
class DrafPesananServer {
  const DrafPesananServer({
    required this.wisata,
    required this.tanggalKunjungan,
    required this.jumlahOrang,
    required this.namaPemesan,
    required this.emailPemesan,
    required this.teleponPemesan,
  });

  final Wisata wisata;
  final DateTime tanggalKunjungan;
  final int jumlahOrang;
  final String namaPemesan;
  final String emailPemesan; // selalu email akun (server memakai email akun)
  final String teleponPemesan;

  /// Perkiraan sebelum promo & biaya admin (untuk layar Booking saja).
  int get perkiraanSubtotal => wisata.hargaMulai * jumlahOrang;

  /// Tanggal dalam bentuk yang diminta server: '2026-11-20'.
  String get tanggalApi {
    final t = tanggalKunjungan;
    return '${t.year.toString().padLeft(4, '0')}-'
        '${t.month.toString().padLeft(2, '0')}-'
        '${t.day.toString().padLeft(2, '0')}';
  }
}

/// Rincian harga hasil hitungan SERVER (POST /akun/pemesanan/hitung).
class RincianHarga {
  const RincianHarga({
    required this.hargaSatuan,
    required this.jumlah,
    required this.subtotal,
    required this.kodePromo,
    required this.persenDiskon,
    required this.diskon,
    required this.metode,
    required this.biayaAdmin,
    required this.total,
    this.promoGalat,
  });

  final int hargaSatuan;
  final int jumlah;
  final int subtotal; // hargaSatuan × jumlah
  final String? kodePromo; // null = tanpa promo
  final int persenDiskon;
  final int diskon;
  final String metode;
  final int biayaAdmin;
  final int total; // subtotal − diskon + biayaAdmin

  /// Alasan kode promo tidak bisa dipakai (null = tidak ada masalah).
  final String? promoGalat;

  factory RincianHarga.fromJson(Map<String, dynamic> json) => RincianHarga(
    hargaSatuan: keInt(json['hargaSatuan']),
    jumlah: keInt(json['jumlah']),
    subtotal: keInt(json['subtotal']),
    kodePromo: json['kodePromo'] as String?,
    persenDiskon: keInt(json['persenDiskon']),
    diskon: keInt(json['diskon']),
    metode: json['metode'] as String? ?? '',
    biayaAdmin: keInt(json['biayaAdmin']),
    total: keInt(json['total']),
    promoGalat: json['promoGalat'] as String?,
  );
}

/// Satu baris tabel `pemesanan` di Laravel, milik pengguna yang login.
/// Nama kolom mengikuti tabel (lihat DATA_AWAL di file admin).
class PesananServer {
  const PesananServer({
    required this.id,
    required this.kode,
    required this.destinasi,
    required this.destinasiId,
    required this.tglPesan,
    required this.tglKunjung,
    required this.tanggalKunjungan,
    required this.jumlah,
    required this.hargaSatuan,
    required this.kodePromo,
    required this.diskon,
    required this.biayaAdmin,
    required this.total,
    required this.metode,
    required this.status,
    required this.nama,
    required this.email,
    required this.hp,
  });

  final int id;
  final String kode; // '#EXP-2026-483920'
  final String destinasi; // NAMA destinasi
  final int? destinasiId;
  final DateTime tglPesan;
  final String tglKunjung; // teks untuk admin: '20 November 2026'
  final DateTime? tanggalKunjungan;
  final int jumlah; // orang
  final int hargaSatuan;
  final String? kodePromo;
  final int diskon;
  final int biayaAdmin;
  final int total;
  final String metode;
  final String status; // 'Menunggu Pembayaran', 'Dikonfirmasi', ...
  final String nama;
  final String email;
  final String hp;

  int get subtotal => hargaSatuan * jumlah;

  factory PesananServer.fromJson(Map<String, dynamic> json) => PesananServer(
    id: keInt(json['id']),
    kode: json['kode'] as String? ?? '',
    destinasi: json['destinasi'] as String? ?? '',
    destinasiId: (json['destinasi_id'] as num?)?.toInt(),
    tglPesan: keTanggal(json['tglPesan']),
    tglKunjung: json['tglKunjung'] as String? ?? '',
    tanggalKunjungan: keTanggalAtauNull(json['tanggalKunjungan']),
    jumlah: keInt(json['jumlah']),
    hargaSatuan: keInt(json['hargaSatuan']),
    kodePromo: json['kodePromo'] as String?,
    diskon: keInt(json['diskon']),
    biayaAdmin: keInt(json['biayaAdmin']),
    total: keInt(json['total']),
    metode: json['metode'] as String? ?? '',
    status: json['status'] as String? ?? '',
    nama: json['nama'] as String? ?? '',
    email: json['email'] as String? ?? '',
    hp: json['hp'] as String? ?? '',
  );
}
