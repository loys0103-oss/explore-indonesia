import 'aktivitas.dart';
import 'fasilitas.dart';
import 'foto_wisata.dart';
import 'kuliner.dart';
import 'tiket.dart';
import 'ulasan.dart';
import 'wisata.dart';

/// "Paket lengkap" untuk halaman Detail Wisata.
///
/// Di database data ini tersebar di banyak tabel (wisata, foto_wisata,
/// fasilitas, aktivitas, kuliner, tiket, ulasan). Repository mengumpulkannya
/// menjadi satu paket, supaya halaman cukup meminta satu kali.
class DetailWisata {
  const DetailWisata({
    required this.wisata,
    required this.namaKategori,
    this.galeri = const [],
    this.fasilitas = const [],
    this.aktivitas = const [],
    this.kuliner = const [],
    this.tiket = const [],
    this.ulasan = const [],
  });

  final Wisata wisata;
  final String namaKategori; // misal "Gunung"
  final List<FotoWisata> galeri;
  final List<Fasilitas> fasilitas;
  final List<Aktivitas> aktivitas;
  final List<Kuliner> kuliner;
  final List<Tiket> tiket;
  final List<Ulasan> ulasan;

  /// Semua alamat foto untuk galeri (foto utama selalu paling depan).
  List<String> get semuaFoto => [
    wisata.fotoUtama,
    for (final f in galeri)
      if (f.url != wisata.fotoUtama) f.url,
  ];

  /// Harga tiket Dewasa (untuk bilah "Pesan Tiket").
  /// Sama dengan "Mulai dari" di kartu Beranda/Jelajah (wisata.hargaMulai),
  /// supaya angka yang dilihat pengguna konsisten di semua halaman.
  int get hargaDewasa {
    for (final t in tiket) {
      if (t.jenis == 'Dewasa') return t.harga;
    }
    return wisata.hargaMulai;
  }
}
