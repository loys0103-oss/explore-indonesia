import 'json_bantu.dart';

/// Bentuk data tabel `foto_wisata` (foto-foto galeri sebuah wisata).
class FotoWisata {
  final int id;
  final int wisataId;
  final String url;
  final String keterangan;
  final int urutan; // urutan tampil di galeri

  const FotoWisata({
    required this.id,
    required this.wisataId,
    required this.url,
    this.keterangan = '',
    this.urutan = 0,
  });

  factory FotoWisata.fromJson(Map<String, dynamic> json) => FotoWisata(
    id: keInt(json['id']),
    wisataId: keInt(json['wisata_id']),
    url: json['url'] ?? '',
    keterangan: json['keterangan'] ?? '',
    urutan: keInt(json['urutan']),
  );
}
