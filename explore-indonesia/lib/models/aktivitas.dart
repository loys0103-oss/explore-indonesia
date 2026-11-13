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
  });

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
