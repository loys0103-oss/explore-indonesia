import 'package:flutter/foundation.dart';

import '../models/wisata.dart';
import 'auth_repository.dart';
import 'data_contoh.dart';
import 'penyimpanan_lokal.dart';
import 'wisata_repository.dart';
import '../utils/bahasa.dart';

/// "Petugas" yang mengurus daftar wisata favorit pengguna yang sedang masuk.
///
/// Memakai ChangeNotifier = bisa "mengumumkan" perubahan. Semua halaman
/// yang mendengarkan (misal Beranda dan Favorit) otomatis ikut berubah
/// saat tombol hati ditekan di salah satu halaman.
class FavoritRepository extends ChangeNotifier {
  FavoritRepository._();
  static final FavoritRepository instance = FavoritRepository._();

  static const _jedaJaringan = Duration(milliseconds: 300);

  // TODO: ganti dengan API Laravel
  // id wisata favorit, dikelompokkan per pengguna.
  final Map<int, Set<int>> _favoritPerPengguna = {};

  int? get _idPengguna => AuthRepository.instance.penggunaAktif?.id;

  static String _kunci(int idPengguna) => 'favorit_$idPengguna';

  /// Favorit milik seorang pengguna. Dibaca dari penyimpanan lokal
  /// (tetap ada setelah refresh); kalau belum pernah disimpan, pakai
  /// data contoh.
  Set<int> _milik(int idPengguna) =>
      _favoritPerPengguna.putIfAbsent(idPengguna, () {
        final tersimpan = PenyimpananLokal.bacaJson(_kunci(idPengguna));
        if (tersimpan is List) {
          return {for (final x in tersimpan) (x as num).toInt()};
        }
        return DataContoh.favorit
            .where((f) => f.userId == idPengguna)
            .map((f) => f.wisataId)
            .toSet();
      });

  /// Apakah wisata ini sudah difavoritkan pengguna yang sedang masuk?
  bool apakahFavorit(int wisataId) {
    final id = _idPengguna;
    return id != null && _milik(id).contains(wisataId);
  }

  /// Jumlah favorit pengguna yang sedang masuk (untuk angka di Profil).
  int get jumlah {
    final id = _idPengguna;
    return id == null ? 0 : _milik(id).length;
  }

  /// Tambah/hapus favorit. Hasil: true = sekarang jadi favorit.
  Future<bool> ubah(int wisataId) async {
    // TODO: ganti dengan API Laravel
    final id = _idPengguna;
    if (id == null) {
      throw AuthException(
        tr(
          'Masuk ke akunmu dulu untuk menyimpan favorit.',
          'Please log in first to save favorites.',
        ),
      );
    }
    final daftar = _milik(id);
    final jadiFavorit = !daftar.contains(wisataId);
    jadiFavorit ? daftar.add(wisataId) : daftar.remove(wisataId);
    await PenyimpananLokal.simpanJson(_kunci(id), daftar.toList());
    notifyListeners(); // umumkan ke semua halaman yang mendengarkan
    return jadiFavorit;
  }

  /// Daftar wisata favorit pengguna yang sedang masuk.
  /// Data wisatanya diambil dari sumber yang sama dengan Beranda/Jelajah
  /// (API Laravel), jadi destinasi baru dari admin juga bisa difavoritkan.
  Future<List<Wisata>> ambilDaftar() async {
    // TODO: ganti dengan API Laravel (daftar favorit masih disimpan di browser)
    await Future.delayed(_jedaJaringan);
    final id = _idPengguna;
    if (id == null) return [];
    final daftar = _milik(id);
    final semua = await WisataRepository().ambilSemua();
    return semua.where((w) => daftar.contains(w.id)).toList();
  }

  /// Lupakan isi memori supaya dibaca ulang dari penyimpanan
  /// (meniru halaman di-refresh, khusus tes).
  @visibleForTesting
  void muatUlang() => _favoritPerPengguna.clear();
}
