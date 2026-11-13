import 'json_bantu.dart';

/// Bentuk data tabel `favorit` (wisata yang disukai seorang pengguna).
/// Isinya hanya "siapa" menyukai "wisata apa".
class Favorit {
  final int id;
  final int userId;
  final int wisataId;
  final DateTime dibuatPada;

  const Favorit({
    required this.id,
    required this.userId,
    required this.wisataId,
    required this.dibuatPada,
  });

  factory Favorit.fromJson(Map<String, dynamic> json) => Favorit(
    id: keInt(json['id']),
    userId: keInt(json['user_id']),
    wisataId: keInt(json['wisata_id']),
    dibuatPada: keTanggal(json['created_at']),
  );
}
