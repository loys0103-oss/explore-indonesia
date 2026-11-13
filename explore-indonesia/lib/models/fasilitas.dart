import 'json_bantu.dart';

/// Bentuk data tabel `fasilitas` (misal "Area Parkir Luas", "Toilet & Difabel").
class Fasilitas {
  final int id;
  final int wisataId;
  final String nama;
  final String keterangan; // misal "Bus, mobil & motor"
  final String ikon; // nama ikon, misal "parkir", "toilet"

  // ---- Terjemahan English dari server (opsional) ----
  // Diisi API Laravel kalau tersedia (kolom *_en). Kalau kosong, aplikasi
  // menampilkan teks asli Bahasa Indonesia + catatan fallback.
  final String? namaEn;
  final String? keteranganEn;

  const Fasilitas({
    required this.id,
    required this.wisataId,
    required this.nama,
    this.keterangan = '',
    this.ikon = '',
    this.namaEn,
    this.keteranganEn,
  });

  factory Fasilitas.fromJson(Map<String, dynamic> json) => Fasilitas(
    id: keInt(json['id']),
    wisataId: keInt(json['wisata_id']),
    nama: json['nama'] ?? '',
    keterangan: json['keterangan'] ?? '',
    ikon: json['ikon'] ?? '',
    namaEn: json['nama_en'],
    keteranganEn: json['keterangan_en'],
  );
}
