import 'json_bantu.dart';

/// Bentuk data tabel `ulasan` (rating & komentar pengunjung).
class Ulasan {
  final int id;
  final int wisataId;
  final int userId;
  final String namaPengguna;
  final int rating; // 1 - 5 bintang
  final String komentar;
  final DateTime tanggal;

  const Ulasan({
    required this.id,
    required this.wisataId,
    required this.userId,
    required this.namaPengguna,
    required this.rating,
    required this.komentar,
    required this.tanggal,
  });

  factory Ulasan.fromJson(Map<String, dynamic> json) => Ulasan(
    id: keInt(json['id']),
    wisataId: keInt(json['wisata_id']),
    userId: keInt(json['user_id']),
    namaPengguna: json['nama_pengguna'] ?? '',
    rating: keInt(json['rating']),
    komentar: json['komentar'] ?? '',
    tanggal: keTanggal(json['created_at']),
  );
}
