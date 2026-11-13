import 'json_bantu.dart';
import 'status.dart';

/// Bentuk data tabel `e_tiket`.
/// E-tiket hanya dibuat SETELAH pembayaran berhasil.
class ETiket {
  final int id;
  final int pemesananId;
  final String kodeQr; // isi yang diubah menjadi gambar QR Code
  final StatusTiket status;
  final DateTime diterbitkanPada;

  const ETiket({
    required this.id,
    required this.pemesananId,
    required this.kodeQr,
    required this.status,
    required this.diterbitkanPada,
  });

  factory ETiket.fromJson(Map<String, dynamic> json) => ETiket(
    id: keInt(json['id']),
    pemesananId: keInt(json['pemesanan_id']),
    kodeQr: json['kode_qr'] ?? '',
    status: StatusTiket.dariKode(json['status']),
    diterbitkanPada: keTanggal(json['created_at']),
  );

  /// Salinan dengan status baru (misal hangus karena pesanan dibatalkan).
  ETiket copyWith({StatusTiket? status}) => ETiket(
    id: id,
    pemesananId: pemesananId,
    kodeQr: kodeQr,
    status: status ?? this.status,
    diterbitkanPada: diterbitkanPada,
  );

  /// SEMUA kolom, untuk penyimpanan lokal (BUKAN untuk API).
  Map<String, dynamic> keJsonLokal() => {
    'id': id,
    'pemesanan_id': pemesananId,
    'kode_qr': kodeQr,
    'status': status.kode,
    'created_at': diterbitkanPada.toIso8601String(),
  };
}
