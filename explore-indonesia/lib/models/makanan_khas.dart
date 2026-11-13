import 'json_bantu.dart';

/// Kelompok makanan khas di halaman Kuliner.
enum KategoriKuliner {
  makananPokok('makanan_pokok'),
  berkuah('berkuah'),
  hidanganIkan('hidangan_ikan'),
  nasiKetupat('nasi_ketupat');

  const KategoriKuliner(this.kode);
  final String kode;

  static KategoriKuliner dariKode(String? kode) => values.firstWhere(
    (k) => k.kode == kode,
    orElse: () => KategoriKuliner.makananPokok,
  );
}

/// Satu makanan khas daerah (bukan tempat makan tertentu).
///
/// Sengaja TIDAK memuat harga atau alamat warung, karena informasi itu
/// harus berasal dari sumber yang jelas (nanti dari API Laravel).
class MakananKhas {
  const MakananKhas({
    required this.id,
    required this.nama,
    required this.asalDaerah,
    required this.asalDaerahEn,
    required this.deskripsi,
    required this.deskripsiEn,
    required this.kategori,
    required this.foto,
    this.wisataId,
  });

  final int id;
  final String nama; // nama makanan (nama diri, tidak diterjemahkan)
  final String asalDaerah; // provinsi/daerah asal
  final String? asalDaerahEn;
  final String deskripsi;
  final String? deskripsiEn;
  final KategoriKuliner kategori;
  final String foto;

  /// Destinasi terdekat yang terkait (boleh kosong).
  final int? wisataId;

  factory MakananKhas.fromJson(Map<String, dynamic> json) => MakananKhas(
    id: keInt(json['id']),
    nama: json['nama'] ?? '',
    asalDaerah: json['asal_daerah'] ?? '',
    asalDaerahEn: json['asal_daerah_en'],
    deskripsi: json['deskripsi'] ?? '',
    deskripsiEn: json['deskripsi_en'],
    kategori: KategoriKuliner.dariKode(json['kategori']),
    foto: json['foto'] ?? '',
    wisataId: json['wisata_id'] == null ? null : keInt(json['wisata_id']),
  );
}
