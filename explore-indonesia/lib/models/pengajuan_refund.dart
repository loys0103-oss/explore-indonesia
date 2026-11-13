import 'json_bantu.dart';

/// Status pengajuan pengembalian dana (refund).
///
/// SEKARANG aplikasi hanya membuat status [diajukan]. Status lain disiapkan
/// untuk diisi oleh server (Laravel / petugas) setelah sistem refund ada.
enum StatusRefund {
  diajukan('diajukan'),
  diproses('diproses'),
  selesai('selesai'),
  ditolak('ditolak');

  const StatusRefund(this.kode);
  final String kode;

  static StatusRefund dariKode(String? kode) => values.firstWhere(
    (s) => s.kode == kode,
    orElse: () => StatusRefund.diajukan,
  );
}

/// Catatan pengajuan refund untuk pesanan LUNAS yang dibatalkan.
/// Bukan bukti uang sudah kembali: prosesnya belum otomatis.
class PengajuanRefund {
  const PengajuanRefund({
    required this.id,
    required this.pemesananId,
    required this.jumlah,
    required this.status,
    required this.diajukanPada,
    required this.alasan,
  });

  final int id;
  final int pemesananId;
  final int jumlah; // rupiah, sama dengan pembayaran yang lunas
  final StatusRefund status;
  final DateTime diajukanPada;
  final String alasan;

  factory PengajuanRefund.fromJson(Map<String, dynamic> json) =>
      PengajuanRefund(
        id: keInt(json['id']),
        pemesananId: keInt(json['pemesanan_id']),
        jumlah: keInt(json['jumlah']),
        status: StatusRefund.dariKode(json['status']),
        diajukanPada: keTanggal(json['created_at']),
        alasan: json['alasan'] ?? '',
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'pemesanan_id': pemesananId,
    'jumlah': jumlah,
    'status': status.kode,
    'created_at': diajukanPada.toIso8601String(),
    'alasan': alasan,
  };
}
