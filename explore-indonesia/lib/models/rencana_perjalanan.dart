import 'json_bantu.dart';

/// Satu destinasi di dalam sebuah rencana perjalanan.
///
/// Nama, lokasi, foto, dan harga tiket ikut DISALIN saat destinasi
/// ditambahkan. Jadi halaman Rencana bisa langsung tampil tanpa
/// mengambil data destinasi lagi dari server.
class ItemRencana {
  final int wisataId;
  final String nama;
  final String lokasi;
  final String fotoUtama;
  final int hargaTiket; // harga tiket per orang saat ditambahkan (rupiah)

  const ItemRencana({
    required this.wisataId,
    required this.nama,
    required this.lokasi,
    required this.fotoUtama,
    required this.hargaTiket,
  });

  factory ItemRencana.fromJson(Map<String, dynamic> json) => ItemRencana(
    wisataId: keInt(json['wisata_id']),
    nama: json['nama'] ?? '',
    lokasi: json['lokasi'] ?? '',
    fotoUtama: json['foto_utama'] ?? '',
    hargaTiket: keInt(json['harga_tiket']),
  );

  Map<String, dynamic> toJson() => {
    'wisata_id': wisataId,
    'nama': nama,
    'lokasi': lokasi,
    'foto_utama': fotoUtama,
    'harga_tiket': hargaTiket,
  };
}

/// Satu rencana perjalanan milik pengguna,
/// misal "Liburan Yogyakarta 3 hari".
///
/// Langkah 1: baru berisi judul dan daftar destinasi.
/// Tanggal, urutan, catatan, dan anggaran ditambahkan di langkah berikutnya.
class RencanaPerjalanan {
  final int id;
  final String judul;
  final DateTime dibuatPada;
  final List<ItemRencana> item;

  const RencanaPerjalanan({
    required this.id,
    required this.judul,
    required this.dibuatPada,
    this.item = const [],
  });

  /// Apakah destinasi ini sudah ada di rencana?
  bool berisi(int wisataId) => item.any((i) => i.wisataId == wisataId);

  /// Salinan rencana dengan sebagian isi diganti.
  RencanaPerjalanan salin({String? judul, List<ItemRencana>? item}) =>
      RencanaPerjalanan(
        id: id,
        judul: judul ?? this.judul,
        dibuatPada: dibuatPada,
        item: item ?? this.item,
      );

  factory RencanaPerjalanan.fromJson(Map<String, dynamic> json) =>
      RencanaPerjalanan(
        id: keInt(json['id']),
        judul: json['judul'] ?? '',
        dibuatPada: keTanggal(json['created_at']),
        item: [
          for (final i in (json['item'] as List? ?? const []))
            if (i is Map) ItemRencana.fromJson(Map<String, dynamic>.from(i)),
        ],
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'judul': judul,
    'created_at': dibuatPada.toIso8601String(),
    'item': [for (final i in item) i.toJson()],
  };
}
