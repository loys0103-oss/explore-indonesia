import 'dart:async';

import '../models/aktivitas.dart';
import '../models/kuliner.dart';
import '../models/ulasan.dart';
import '../models/wisata.dart';
import 'api_client.dart';
import 'data_contoh.dart';
import 'data_contoh_detail.dart';

/// Ulasan, aktivitas, dan kuliner sekitar untuk satu wisata
/// (bagian bawah halaman Detail Wisata).
class PelengkapDetail {
  const PelengkapDetail({
    this.ulasan = const [],
    this.aktivitas = const [],
    this.kuliner = const [],
  });

  final List<Ulasan> ulasan;
  final List<Aktivitas> aktivitas;
  final List<Kuliner> kuliner;
}

/// "Sumber" data wisata untuk [WisataRepository].
///
/// Perumpamaan: repository adalah petugas gudang, sumber adalah truk
/// pemasoknya. Petugas tidak peduli truk mana yang datang; isinya sama.
/// Ada dua truk:
/// - [SumberWisataApi]   -> mengambil dari API Laravel (dipakai aplikasi).
/// - [SumberWisataLokal] -> memakai data contoh (dipakai tes, tanpa server).
abstract class SumberWisata {
  /// Semua wisata yang boleh tampil di aplikasi.
  Future<List<Wisata>> ambilSemua();

  /// Ulasan, aktivitas, dan kuliner sekitar untuk [wisata].
  Future<PelengkapDetail> ambilPelengkap(Wisata wisata);

  /// Lupakan data yang sudah diingat, supaya permintaan berikutnya
  /// mengambil data baru (mis. setelah tombol "Coba Lagi").
  void lupakan() {}
}

/// Mengambil wisata dari GET /api/destinasi dan data pelengkap dari
/// GET /api/destinasi/{id}/pelengkap.
///
/// - Hanya destinasi berstatus **Aktif** yang tampil (Draf/Nonaktif disembunyikan).
/// - Daftar wisata diingat selama [lamaIngat] supaya Beranda (yang meminta
///   6 hal sekaligus) cukup sekali menghubungi server.
/// - Data pelengkap SELALU diambil baru setiap halaman Detail dibuka,
///   supaya perubahan dari admin (mis. ulasan disembunyikan) langsung terlihat.
class SumberWisataApi extends SumberWisata {
  SumberWisataApi({this.lamaIngat = const Duration(seconds: 30)});

  final Duration lamaIngat;

  Future<List<Wisata>>? _permintaan;
  DateTime? _waktuAmbil;

  @override
  Future<List<Wisata>> ambilSemua() {
    final masihBaru =
        _waktuAmbil != null &&
        DateTime.now().difference(_waktuAmbil!) < lamaIngat;
    if (_permintaan != null && masihBaru) return _permintaan!;

    _waktuAmbil = DateTime.now();
    final permintaan = _ambilDariServer();
    _permintaan = permintaan;
    // Kalau gagal, jangan diingat: percobaan berikutnya menghubungi server lagi.
    // (Error-nya tetap diteruskan ke halaman yang meminta.)
    unawaited(
      permintaan.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_permintaan, permintaan)) lupakan();
        },
      ),
    );
    return permintaan;
  }

  Future<List<Wisata>> _ambilDariServer() async {
    final json = await ApiClient.ambil('/destinasi');
    if (json is! List) {
      throw ApiException('Format data destinasi dari server tidak dikenal.');
    }
    final idKategori = {for (final k in DataContoh.kategori) k.nama: k.id};
    return [
      for (final baris in json.whereType<Map<String, dynamic>>())
        if (baris['status'] == 'Aktif')
          // jumlahUlasan dihitung server dari tabel ulasan (status Tampil).
          Wisata.dariDestinasiApi(baris, idKategori: idKategori),
    ];
  }

  @override
  Future<PelengkapDetail> ambilPelengkap(Wisata wisata) async {
    final json = await ApiClient.ambil('/destinasi/${wisata.id}/pelengkap');
    if (json is! Map<String, dynamic>) {
      throw ApiException('Format data pelengkap dari server tidak dikenal.');
    }
    List<Map<String, dynamic>> daftar(String kunci) =>
        (json[kunci] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
    return PelengkapDetail(
      ulasan: [
        for (final u in daftar('ulasan'))
          Ulasan.dariApi(u, wisataId: wisata.id),
      ],
      aktivitas: [
        for (final a in daftar('aktivitas'))
          // Tabel aktivitas belum punya foto -> pakai foto destinasinya.
          Aktivitas.dariApi(
            a,
            wisataId: wisata.id,
            fotoCadangan: wisata.fotoUtama,
          ),
      ],
      kuliner: [
        for (final k in daftar('kuliner'))
          Kuliner.dariApi(k, wisataId: wisata.id),
      ],
    );
  }

  @override
  void lupakan() {
    _permintaan = null;
    _waktuAmbil = null;
  }
}

/// Memakai data contoh di `data_contoh.dart` (cara lama, tanpa server).
class SumberWisataLokal extends SumberWisata {
  static const _jedaJaringan = Duration(milliseconds: 400);

  @override
  Future<List<Wisata>> ambilSemua() async {
    // Jeda pura-pura, seolah-olah sedang mengambil data dari server.
    await Future.delayed(_jedaJaringan);
    return List.of(DataContoh.wisata);
  }

  @override
  Future<PelengkapDetail> ambilPelengkap(Wisata wisata) async {
    final idLokal = cocokkanWisataLokal(wisata.nama)?.id;
    bool milik(int wisataId) => idLokal != null && wisataId == idLokal;
    return PelengkapDetail(
      ulasan: DataContohDetail.ulasan.where((u) => milik(u.wisataId)).toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal)),
      aktivitas: DataContohDetail.aktivitas
          .where((a) => milik(a.wisataId))
          .toList(),
      kuliner: DataContohDetail.kuliner.where((k) => milik(k.wisataId)).toList()
        ..sort((a, b) => a.jarakKm.compareTo(b.jarakKm)),
    );
  }
}

/// Nama di Supabase yang berbeda dengan nama di data contoh Flutter.
/// Kunci & isi ditulis huruf kecil.
const _namaLain = {'kepulauan raja ampat': 'raja ampat'};

/// Mencari wisata di data contoh Flutter yang SAMA dengan destinasi dari
/// server, berdasarkan NAMA (bukan id, karena nomor id-nya bisa berbeda).
///
/// Dipakai untuk data pelengkap yang belum punya tabel di Laravel:
/// galeri, fasilitas, tiket. Hasilnya null kalau destinasi itu tidak ada
/// di data contoh (mis. Taman Laut Bunaken, Pantai Sangihe).
Wisata? cocokkanWisataLokal(String nama) {
  final kunci = nama.trim().toLowerCase();
  final dicari = _namaLain[kunci] ?? kunci;
  for (final w in DataContoh.wisata) {
    if (w.nama.toLowerCase() == dicari) return w;
  }
  return null;
}
