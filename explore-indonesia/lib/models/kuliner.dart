import 'json_bantu.dart';

/// Bentuk data tabel `kuliner` (tempat makan di sekitar wisata).
/// Hanya informasi, BUKAN untuk memesan makanan.
class Kuliner {
  final int id;
  final int wisataId; // dekat wisata mana
  final String nama; // misal "Bakso Hangat Bromo & Wedang Pokak"
  final String foto;
  final String lokasi; // alamat singkat
  final double jarakKm; // jarak dari wisata, dalam kilometer
  final String deskripsi;
  final String? deskripsiEn; // terjemahan dari server (opsional)
  final int hargaMin;
  final int hargaMaks;
  final String jamBuka; // misal "09.00 - 22.00 WIB"
  final double rating;
  final int jumlahUlasan;
  final List<String> label; // misal ["Masakan Jawa", "Halal"]
  final List<MenuKuliner> menuRekomendasi;

  const Kuliner({
    required this.id,
    required this.wisataId,
    required this.nama,
    required this.foto,
    required this.lokasi,
    required this.jarakKm,
    required this.deskripsi,
    this.deskripsiEn,
    required this.hargaMin,
    required this.hargaMaks,
    required this.jamBuka,
    required this.rating,
    this.jumlahUlasan = 0,
    this.label = const [],
    this.menuRekomendasi = const [],
  });

  factory Kuliner.fromJson(Map<String, dynamic> json) => Kuliner(
    id: keInt(json['id']),
    wisataId: keInt(json['wisata_id']),
    nama: json['nama'] ?? '',
    foto: json['foto'] ?? '',
    lokasi: json['lokasi'] ?? '',
    jarakKm: keDouble(json['jarak_km']),
    deskripsi: json['deskripsi'] ?? '',
    deskripsiEn: json['deskripsi_en'],
    hargaMin: keInt(json['harga_min']),
    hargaMaks: keInt(json['harga_maks']),
    jamBuka: json['jam_buka'] ?? '',
    rating: keDouble(json['rating']),
    jumlahUlasan: keInt(json['jumlah_ulasan']),
    label: List<String>.from(json['label'] ?? const []),
    menuRekomendasi: (json['menu_rekomendasi'] as List? ?? const [])
        .map((m) => MenuKuliner.fromJson(m as Map<String, dynamic>))
        .toList(),
  );

  /// Membaca satu baris tabel `kuliner` dari API Laravel kita
  /// (nama, destinasi, jenis, hargaRata, jamBuka, rating, status).
  /// Tabel itu belum punya foto, lokasi, jarak, deskripsi, dan menu:
  /// semuanya dikosongkan, dan KartuKuliner menyembunyikan bagian yang kosong.
  factory Kuliner.dariApi(Map<String, dynamic> json, {required int wisataId}) {
    final harga = keInt(json['hargaRata']);
    final jenis = (json['jenis'] as String?)?.trim() ?? '';
    return Kuliner(
      id: keInt(json['id']),
      wisataId: wisataId,
      nama: json['nama'] ?? '',
      foto: '',
      lokasi: '',
      jarakKm: 0,
      deskripsi: '',
      hargaMin: harga, // harga rata-rata -> ditampilkan sebagai satu harga
      hargaMaks: harga,
      jamBuka: json['jamBuka'] ?? '',
      rating: keDouble(json['rating']),
      label: [if (jenis.isNotEmpty) jenis], // mis. "Masakan Tradisional"
    );
  }
}

/// Satu menu andalan di tempat kuliner (misal "Bakso Spesial Rusuk Kuah Rempah").
/// Di database bisa berupa tabel `menu_kuliner` atau kolom JSON di tabel kuliner.
class MenuKuliner {
  final String nama;
  final String deskripsi;
  final int harga;
  final String foto;

  const MenuKuliner({
    required this.nama,
    this.deskripsi = '',
    required this.harga,
    this.foto = '',
  });

  factory MenuKuliner.fromJson(Map<String, dynamic> json) => MenuKuliner(
    nama: json['nama'] ?? '',
    deskripsi: json['deskripsi'] ?? '',
    harga: keInt(json['harga']),
    foto: json['foto'] ?? '',
  );
}
