import 'json_bantu.dart';

/// Bentuk data tabel `detail_pemesanan` (satu baris di nota).
/// Contoh: "2 x Tiket Dewasa @ Rp 350.000".
class DetailPemesanan {
  final int id;
  final int pemesananId;
  final int tiketId;
  final String jenisTiket;
  final int jumlah;
  final int hargaSatuan;

  const DetailPemesanan({
    required this.id,
    required this.pemesananId,
    required this.tiketId,
    required this.jenisTiket,
    required this.jumlah,
    required this.hargaSatuan,
  });

  int get subtotal => jumlah * hargaSatuan;

  factory DetailPemesanan.fromJson(Map<String, dynamic> json) =>
      DetailPemesanan(
        id: keInt(json['id']),
        pemesananId: keInt(json['pemesanan_id']),
        tiketId: keInt(json['tiket_id']),
        jenisTiket: json['jenis_tiket'] ?? '',
        jumlah: keInt(json['jumlah']),
        hargaSatuan: keInt(json['harga_satuan']),
      );

  Map<String, dynamic> toJson() => {'tiket_id': tiketId, 'jumlah': jumlah};

  /// SEMUA kolom, untuk penyimpanan lokal (BUKAN untuk API).
  Map<String, dynamic> keJsonLokal() => {
    'id': id,
    'pemesanan_id': pemesananId,
    'tiket_id': tiketId,
    'jenis_tiket': jenisTiket,
    'jumlah': jumlah,
    'harga_satuan': hargaSatuan,
  };
}
