import 'json_bantu.dart';

/// Bentuk data tabel `wisata` (satu tempat wisata).
///
/// Perumpamaan: ini seperti "formulir kosong" untuk satu tempat wisata.
/// Setiap wisata harus mengisi kolom yang sama: nama, lokasi, harga, dst.
///
/// Data pelengkap (foto galeri, fasilitas, aktivitas, kuliner, tiket, ulasan)
/// disimpan di tabel terpisah dan punya model sendiri.
class Wisata {
  final int id;
  final int kategoriId; // Alam / Pantai
  final int? subkategoriId; // Gunung / Danau / ... (boleh kosong)
  final String nama;
  final String lokasi; // ringkas, misal "Papua Barat"
  final String alamat; // lengkap
  final String ringkasan; // satu baris, misal "Kepulauan Karst Tropis"
  final String deskripsi;

  // ---- Terjemahan English dari server (opsional) ----
  // Diisi API Laravel kalau tersedia (kolom *_en). Kalau kosong, aplikasi
  // menampilkan teks asli Bahasa Indonesia + catatan fallback.
  final String? ringkasanEn;
  final String? deskripsiEn;
  final int hargaMulai; // harga tiket termurah, dalam rupiah
  final String jamOperasional; // misal "06.00 - 18.00 WIT"
  final double latitude;
  final double longitude;
  final double rating; // 0 - 5
  final int jumlahUlasan;
  final String fotoUtama; // alamat foto (URL dari API, atau aset contoh)
  final List<String> label; // misal ["Bahari", "UNESCO"]
  final bool populer;
  final DateTime dibuatPada; // dipakai untuk "Wisata Terbaru"

  const Wisata({
    required this.id,
    required this.kategoriId,
    this.subkategoriId,
    required this.nama,
    required this.lokasi,
    required this.alamat,
    required this.ringkasan,
    required this.deskripsi,
    this.ringkasanEn,
    this.deskripsiEn,
    required this.hargaMulai,
    required this.jamOperasional,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.jumlahUlasan,
    required this.fotoUtama,
    this.label = const [],
    this.populer = false,
    required this.dibuatPada,
  });

  factory Wisata.fromJson(Map<String, dynamic> json) => Wisata(
    id: keInt(json['id']),
    kategoriId: keInt(json['kategori_id']),
    subkategoriId: json['subkategori_id'] == null
        ? null
        : keInt(json['subkategori_id']),
    nama: json['nama'] ?? '',
    lokasi: json['lokasi'] ?? '',
    alamat: json['alamat'] ?? '',
    ringkasan: json['ringkasan'] ?? '',
    deskripsi: json['deskripsi'] ?? '',
    ringkasanEn: json['ringkasan_en'],
    deskripsiEn: json['deskripsi_en'],
    hargaMulai: keInt(json['harga_mulai']),
    jamOperasional: json['jam_operasional'] ?? '',
    latitude: keDouble(json['latitude']),
    longitude: keDouble(json['longitude']),
    rating: keDouble(json['rating']),
    jumlahUlasan: keInt(json['jumlah_ulasan']),
    fotoUtama: json['foto_utama'] ?? '',
    label: List<String>.from(json['label'] ?? const []),
    populer: json['populer'] == true || json['populer'] == 1,
    dibuatPada: keTanggal(json['created_at']),
  );
}
