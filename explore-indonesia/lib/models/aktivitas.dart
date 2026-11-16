import 'json_bantu.dart';

/// Bentuk data tabel `aktivitas` (kegiatan yang TERSEDIA di satu wisata,
/// misal "Trekking Puncak Padar" hanya ada di Labuan Bajo).
class Aktivitas {
  final int id;
  final int wisataId;
  final String nama;
  final String deskripsi;
  final String foto;
  final String durasi; // misal "2 Jam"

  // ---- Terjemahan English dari server (opsional) ----
  // Diisi API Laravel kalau tersedia (kolom *_en). Kalau kosong, aplikasi
  // menampilkan teks asli Bahasa Indonesia + catatan fallback.
  final String? namaEn;
  final String? deskripsiEn;
  final String? durasiEn;

  // ---- Dari tabel aktivitas di admin (null = tidak diketahui) ----
  final int? harga; // per orang; 0 = gratis
  final int? kuota; // orang per hari

  const Aktivitas({
    required this.id,
    required this.wisataId,
    required this.nama,
    required this.deskripsi,
    required this.foto,
    this.durasi = '',
    this.namaEn,
    this.deskripsiEn,
    this.durasiEn,
    this.harga,
    this.kuota,
  });

  /// Membaca satu baris tabel `aktivitas` dari API Laravel kita
  /// (nama, destinasi, harga, kuota, status, deskripsi).
  /// Tabel itu belum punya kolom foto & durasi: foto memakai [fotoCadangan]
  /// (foto destinasinya), durasi dikosongkan.
  factory Aktivitas.dariApi(
    Map<String, dynamic> json, {
    required int wisataId,
    String fotoCadangan = '',
  }) => Aktivitas(
    id: keInt(json['id']),
    wisataId: wisataId,
    nama: json['nama'] ?? '',
    deskripsi: json['deskripsi'] ?? '',
    foto: fotoCadangan,
    harga: keInt(json['harga']),
    kuota: keInt(json['kuota']),
  );

  factory Aktivitas.fromJson(Map<String, dynamic> json) => Aktivitas(
    id: keInt(json['id']),
    wisataId: keInt(json['wisata_id']),
    nama: json['nama'] ?? '',
    deskripsi: json['deskripsi'] ?? '',
    foto: json['foto'] ?? '',
    durasi: json['durasi'] ?? '',
    namaEn: json['nama_en'],
    deskripsiEn: json['deskripsi_en'],
    durasiEn: json['durasi_en'],
  );
}
