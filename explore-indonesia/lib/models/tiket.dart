import 'json_bantu.dart';

/// Bentuk data tabel `tiket` (jenis tiket di satu wisata).
/// Contoh: Dewasa Rp 350.000, Anak-anak Rp 175.000, Wisatawan Mancanegara.
class Tiket {
  final int id;
  final int wisataId;
  final String jenis; // "Dewasa", "Anak-anak", ...
  final String keterangan; // "Usia 12 tahun ke atas"
  final int harga;

  // ---- Terjemahan English dari server (opsional) ----
  // Diisi API Laravel kalau tersedia (kolom *_en). Kalau kosong, aplikasi
  // menampilkan teks asli Bahasa Indonesia + catatan fallback.
  final String? keteranganEn;

  final int maksPerPesanan; // batas jumlah per pesanan (desain: "Maks. 10")

  const Tiket({
    required this.id,
    required this.wisataId,
    required this.jenis,
    this.keterangan = '',
    required this.harga,
    this.maksPerPesanan = 10,
    this.keteranganEn,
  });

  factory Tiket.fromJson(Map<String, dynamic> json) => Tiket(
    id: keInt(json['id']),
    wisataId: keInt(json['wisata_id']),
    jenis: json['jenis'] ?? '',
    keterangan: json['keterangan'] ?? '',
    harga: keInt(json['harga']),
    maksPerPesanan: keInt(json['maks_per_pesanan'], 10),
    keteranganEn: json['keterangan_en'],
  );
}
