import 'json_bantu.dart';
import 'status.dart';

/// Bentuk data tabel `pembayaran`.
///
/// Satu pemesanan bisa punya lebih dari satu percobaan pembayaran
/// (misal gagal dulu, lalu bayar ulang dengan metode lain).
class Pembayaran {
  final int id;
  final int pemesananId;
  final String metode; // kode metode, misal "bca_va", "qris", "gopay"
  final String? nomorVa; // nomor Virtual Account (kalau transfer bank)
  final int jumlah;
  final StatusPembayaran status;
  final DateTime batasWaktu; // setelah lewat, pembayaran kedaluwarsa
  final DateTime? dibayarPada; // terisi HANYA jika status berhasil

  const Pembayaran({
    required this.id,
    required this.pemesananId,
    required this.metode,
    this.nomorVa,
    required this.jumlah,
    required this.status,
    required this.batasWaktu,
    this.dibayarPada,
  });

  /// Satu-satunya cara aplikasi boleh menyimpulkan "lunas".
  bool get sudahLunas => status == StatusPembayaran.berhasil;

  /// Salinan dengan status baru. [dibayarPada] hanya boleh diisi
  /// bersamaan dengan status berhasil.
  Pembayaran copyWith({StatusPembayaran? status, DateTime? dibayarPada}) {
    final statusBaru = status ?? this.status;
    return Pembayaran(
      id: id,
      pemesananId: pemesananId,
      metode: metode,
      nomorVa: nomorVa,
      jumlah: jumlah,
      status: statusBaru,
      batasWaktu: batasWaktu,
      dibayarPada: statusBaru == StatusPembayaran.berhasil
          ? (dibayarPada ?? this.dibayarPada)
          : null,
    );
  }

  factory Pembayaran.fromJson(Map<String, dynamic> json) => Pembayaran(
    id: keInt(json['id']),
    pemesananId: keInt(json['pemesanan_id']),
    metode: json['metode'] ?? '',
    nomorVa: json['nomor_va'],
    jumlah: keInt(json['jumlah']),
    status: StatusPembayaran.dariKode(json['status']),
    batasWaktu: keTanggal(json['batas_waktu']),
    dibayarPada: keTanggalAtauNull(json['dibayar_pada']),
  );

  /// SEMUA kolom, untuk penyimpanan lokal (BUKAN untuk API).
  Map<String, dynamic> keJsonLokal() => {
    'id': id,
    'pemesanan_id': pemesananId,
    'metode': metode,
    'nomor_va': nomorVa,
    'jumlah': jumlah,
    'status': status.kode,
    'batas_waktu': batasWaktu.toIso8601String(),
    'dibayar_pada': dibayarPada?.toIso8601String(),
  };
}
