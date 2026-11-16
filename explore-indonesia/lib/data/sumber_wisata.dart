import 'dart:async';

import '../models/wisata.dart';
import 'api_client.dart';
import 'data_contoh.dart';

/// "Sumber" daftar wisata untuk [WisataRepository].
///
/// Perumpamaan: repository adalah petugas gudang, sumber adalah truk
/// pemasoknya. Petugas tidak peduli truk mana yang datang; isinya sama-sama
/// daftar [Wisata]. Ada dua truk:
/// - [SumberWisataApi]   -> mengambil dari API Laravel (dipakai aplikasi).
/// - [SumberWisataLokal] -> memakai data contoh (dipakai tes, tanpa server).
abstract class SumberWisata {
  /// Semua wisata yang boleh tampil di aplikasi.
  Future<List<Wisata>> ambilSemua();

  /// Lupakan data yang sudah diingat, supaya permintaan berikutnya
  /// mengambil data baru (mis. setelah tombol "Coba Lagi").
  void lupakan() {}
}

/// Mengambil wisata dari GET /api/destinasi.
///
/// - Hanya destinasi berstatus **Aktif** yang tampil (Draf/Nonaktif disembunyikan).
/// - Hasil diingat selama [lamaIngat] supaya Beranda (yang meminta 6 hal
///   sekaligus) cukup sekali menghubungi server.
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
          Wisata.dariDestinasiApi(
            baris,
            idKategori: idKategori,
            // Jumlah ulasan belum ada di tabel destinasi. SEMENTARA diambil
            // dari data contoh (sama dengan daftar ulasan di halaman Detail),
            // sampai tabel ulasan disambungkan di Langkah 2.
            jumlahUlasan:
                cocokkanWisataLokal(baris['nama'] as String? ?? '')
                    ?.jumlahUlasan ??
                0,
          ),
    ];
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
}

/// Nama di Supabase yang berbeda dengan nama di data contoh Flutter.
/// Kunci & isi ditulis huruf kecil.
const _namaLain = {'kepulauan raja ampat': 'raja ampat'};

/// Mencari wisata di data contoh Flutter yang SAMA dengan destinasi dari
/// server, berdasarkan NAMA (bukan id, karena nomor id-nya bisa berbeda).
///
/// Dipakai untuk data pelengkap yang belum punya tabel di Laravel:
/// galeri, fasilitas, tiket, aktivitas, kuliner sekitar, ulasan.
/// Hasilnya null kalau destinasi itu tidak ada di data contoh
/// (mis. Taman Laut Bunaken, Pantai Sangihe).
Wisata? cocokkanWisataLokal(String nama) {
  final kunci = nama.trim().toLowerCase();
  final dicari = _namaLain[kunci] ?? kunci;
  for (final w in DataContoh.wisata) {
    if (w.nama.toLowerCase() == dicari) return w;
  }
  return null;
}
