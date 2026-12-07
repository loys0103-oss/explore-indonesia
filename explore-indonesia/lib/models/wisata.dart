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

  /// Kontak pengelola (telepon/WhatsApp/email). Kosong = belum diisi admin.
  /// Dipakai Mode Perjalanan Offline.
  final String kontak;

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
    this.kontak = '',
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
    kontak: (json['kontak'] as String?)?.trim() ?? '',
  );

  /// Membaca satu baris tabel `destinasi` dari API Laravel kita
  /// (GET /api/destinasi). Nama kolomnya mengikuti admin, jadi perlu
  /// "diterjemahkan" ke nama yang dipakai aplikasi:
  ///
  /// | Laravel (destinasi)   | Flutter (Wisata)        |
  /// |-----------------------|-------------------------|
  /// | provinsi              | lokasi                  |
  /// | harga                 | hargaMulai              |
  /// | jamBuka               | jamOperasional          |
  /// | foto ('bromo.jpg')    | fotoUtama (alamat aset) |
  /// | kategori ('Alam')     | kategoriId (1)          |
  /// | subkategori ('Gunung')| subkategoriId (11)      |
  /// | jumlahUlasan (hitungan)| jumlahUlasan           |
  ///
  /// [idKategori] = peta nama kategori/subkategori -> id, mis. {'Alam': 1}.
  /// `jumlahUlasan` bukan kolom tabel: dihitung server dari tabel ulasan
  /// (yang berstatus Tampil). Kalau tidak dikirim, dipakai [jumlahUlasan].
  factory Wisata.dariDestinasiApi(
    Map<String, dynamic> json, {
    required Map<String, int> idKategori,
    int jumlahUlasan = 0,
  }) {
    final id = keInt(json['id']);
    final foto = (json['foto'] as String?)?.trim() ?? '';
    return Wisata(
      id: id,
      kategoriId: idKategori[json['kategori']] ?? 0,
      subkategoriId: idKategori[json['subkategori']],
      nama: json['nama'] ?? '',
      lokasi: json['provinsi'] ?? '',
      alamat: json['alamat'] ?? '',
      ringkasan: json['ringkasan'] ?? '',
      deskripsi: json['deskripsi'] ?? '',
      hargaMulai: keInt(json['harga']),
      jamOperasional: json['jamBuka'] ?? '',
      // Kosong di server = 0. Peta lokasi lalu memakai alamat (lihat PetaLokasi).
      latitude: keDouble(json['latitude']),
      longitude: keDouble(json['longitude']),
      rating: keDouble(json['rating']),
      jumlahUlasan: json.containsKey('jumlahUlasan')
          ? keInt(json['jumlahUlasan'])
          : jumlahUlasan,
      // Untuk sekarang kolom foto berisi NAMA FILE di assets/images/contoh/.
      // Kalau nanti berisi alamat internet (http...), dipakai apa adanya.
      fotoUtama: foto.isEmpty
          ? ''
          : foto.startsWith('http')
          ? foto
          : 'assets/images/contoh/$foto',
      label: List<String>.from(json['label'] ?? const []),
      populer: json['populer'] == true || json['populer'] == 1,
      // Tabel destinasi tidak punya tanggal dibuat. Nomor id dipakai sebagai
      // gantinya: id lebih besar = ditambahkan lebih baru ("Wisata Terbaru").
      dibuatPada: DateTime(2025).add(Duration(days: id)),
      kontak: (json['kontak'] as String?)?.trim() ?? '',
    );
  }

  /// Apakah koordinat peta diisi? (0,0 berarti kosong.)
  bool get punyaKoordinat => latitude != 0 || longitude != 0;
}
