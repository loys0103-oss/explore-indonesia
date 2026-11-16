import 'json_bantu.dart';

/// Bentuk data tabel `pengguna` di Laravel (akun wisatawan).
///
/// Nama class-nya "Pengguna" (bukan "User") supaya tidak tertukar dengan
/// class bawaan paket lain. Kata sandi TIDAK pernah disimpan di sini;
/// kata sandi hanya dikirim ke server saat login/daftar.
class Pengguna {
  final int id;
  final String nama;
  final String email;
  final String telepon;
  final String? foto;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.email,
    required this.telepon,
    this.foto,
  });

  factory Pengguna.fromJson(Map<String, dynamic> json) => Pengguna(
    id: keInt(json['id']),
    nama: json['name'] ?? json['nama'] ?? '', // Laravel memakai "name"
    email: json['email'] ?? '',
    // Tabel pengguna di Laravel memakai kolom "hp".
    telepon: json['telepon'] ?? json['hp'] ?? json['phone'] ?? '',
    foto: json['foto'],
  );

  /// Mengubah objek menjadi JSON (dipakai untuk menyimpan sesi di browser).
  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'email': email,
    'telepon': telepon,
    'foto': foto,
  };

  /// Membuat salinan dengan beberapa data diganti (dipakai saat ubah profil).
  Pengguna copyWith({String? nama, String? email, String? telepon}) => Pengguna(
    id: id,
    nama: nama ?? this.nama,
    email: email ?? this.email,
    telepon: telepon ?? this.telepon,
    foto: foto,
  );
}
