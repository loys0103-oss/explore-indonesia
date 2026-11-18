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
    this.ulasan,
  });

  /// Ulasan yang sudah ditulis untuk pesanan ini (null = belum).
  final UlasanSaya? ulasan;

  /// E-tiket tersedia (dari server) untuk status ini.
  bool get punyaETiket => status == 'Dikonfirmasi' || status == 'Selesai';

  /// Boleh menulis ulasan: kunjungan Selesai dan belum pernah diulas.
  bool get bolehDiulas => status == 'Selesai' && ulasan == null;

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
    ulasan: json['ulasan'] is Map
        ? UlasanSaya.fromJson(Map<String, dynamic>.from(json['ulasan'] as Map))
        : null,
  );
}

/// Ulasan yang ditulis pengguna untuk satu pesanan (tabel `ulasan`).
class UlasanSaya {
  const UlasanSaya({
    required this.rating,
    required this.komentar,
    required this.tanggal,
    required this.status,
  });

  final int rating; // 1–5
  final String komentar;
  final DateTime tanggal;

  /// 'Disembunyikan' (menunggu admin) atau 'Tampil'.
  final String status;

  bool get tampil => status == 'Tampil';

  factory UlasanSaya.fromJson(Map<String, dynamic> json) => UlasanSaya(
    rating: keInt(json['rating']),
    komentar: json['komentar'] as String? ?? '',
    tanggal: keTanggal(json['tanggal']),
    status: json['status'] as String? ?? '',
  );
}

/// E-tiket dari server (GET /akun/pemesanan/{id}/etiket). Hanya ada untuk
/// pesanan Dikonfirmasi (berlaku) atau Selesai (sudah dipakai).
class ETiketServer {
  const ETiketServer({
    required this.kode,
    required this.destinasi,
    required this.tglKunjung,
    required this.tanggalKunjungan,
    required this.jumlah,
    required this.nama,
    required this.status,
    required this.berlaku,
    required this.isiQr,
  });

  final String kode;
  final String destinasi;
  final String tglKunjung;
  final DateTime? tanggalKunjungan;
  final int jumlah;
  final String nama;
  final String status;
  final bool berlaku; // true = Dikonfirmasi; false = Selesai (sudah dipakai)
  final String isiQr;

  factory ETiketServer.fromJson(Map<String, dynamic> json) => ETiketServer(
    kode: json['kode'] as String? ?? '',
    destinasi: json['destinasi'] as String? ?? '',
    tglKunjung: json['tglKunjung'] as String? ?? '',
    tanggalKunjungan: keTanggalAtauNull(json['tanggalKunjungan']),
    jumlah: keInt(json['jumlah']),
    nama: json['nama'] as String? ?? '',
    status: json['status'] as String? ?? '',
    berlaku: json['berlaku'] == true,
    isiQr: json['isiQr'] as String? ?? '',
  );
}
