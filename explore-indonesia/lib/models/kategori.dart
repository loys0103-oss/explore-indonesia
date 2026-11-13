import 'json_bantu.dart';

/// Bentuk data tabel `kategori`.
///
/// Kategori bisa bertingkat:
/// - Kategori utama: Alam, Pantai, Kuliner  -> parentId = null
/// - Subkategori Alam: Gunung, Air Terjun, Danau, Hutan, Bukit -> parentId = id Alam
///
/// Perumpamaan: seperti rak buku. "Alam" adalah raknya,
/// "Gunung" dan "Danau" adalah sekat-sekat di dalam rak itu.
class Kategori {
  final int id;
  final String nama;
  final String slug; // nama pendek tanpa spasi, misal "air-terjun"
  final int? parentId; // null = kategori utama

  const Kategori({
    required this.id,
    required this.nama,
    required this.slug,
    this.parentId,
  });

  bool get adalahSubkategori => parentId != null;

  /// Mengubah JSON dari API Laravel menjadi objek Kategori.
  factory Kategori.fromJson(Map<String, dynamic> json) => Kategori(
    id: keInt(json['id']),
    nama: json['nama'] ?? '',
    slug: json['slug'] ?? '',
    parentId: json['parent_id'] == null ? null : keInt(json['parent_id']),
  );
}
