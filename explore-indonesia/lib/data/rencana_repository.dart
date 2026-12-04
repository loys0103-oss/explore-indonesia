import 'package:flutter/foundation.dart';

import '../models/rencana_perjalanan.dart';
import '../utils/bahasa.dart';
import 'auth_repository.dart';
import 'penyimpanan_lokal.dart';

/// "Petugas" yang mengurus Rencana Perjalanan pengguna yang sedang masuk.
///
/// Untuk sekarang data disimpan di browser (localStorage) per pengguna,
/// dengan kunci `rencana_<id pengguna>`. Nanti bisa dipindah ke Laravel
/// seperti Favorit.
///
/// Memakai ChangeNotifier: halaman yang mendengarkan (misal halaman
/// Rencana) otomatis ikut berubah saat destinasi ditambahkan.
class RencanaRepository extends ChangeNotifier {
  RencanaRepository._();
  static final RencanaRepository instance = RencanaRepository._();

  int? get _idPengguna => AuthRepository.instance.penggunaAktif?.id;

  static String _kunci(int idPengguna) => 'rencana_$idPengguna';

  // Rencana yang sudah dibaca, dikelompokkan per pengguna.
  final Map<int, List<RencanaPerjalanan>> _perPengguna = {};

  static AuthException _perluMasuk() => AuthException(
    tr(
      'Masuk ke akunmu dulu untuk menyusun rencana perjalanan.',
      'Please log in first to plan a trip.',
    ),
    perluMasuk: true,
  );

  List<RencanaPerjalanan> _milik(int idPengguna) =>
      _perPengguna.putIfAbsent(idPengguna, () {
        final tersimpan = PenyimpananLokal.bacaJson(_kunci(idPengguna));
        if (tersimpan is! List) return [];
        return [
          for (final r in tersimpan)
            if (r is Map)
              RencanaPerjalanan.fromJson(Map<String, dynamic>.from(r)),
        ];
      });

  Future<void> _simpan(int idPengguna) async {
    await PenyimpananLokal.simpanJson(_kunci(idPengguna), [
      for (final r in _milik(idPengguna)) r.toJson(),
    ]);
    notifyListeners(); // umumkan ke semua halaman yang mendengarkan
  }

  // ===================================================== dipakai halaman

  /// Semua rencana pengguna yang sedang masuk (terbaru dulu).
  /// Belum masuk = daftar kosong.
  List<RencanaPerjalanan> get daftar {
    final id = _idPengguna;
    if (id == null) return const [];
    return List.unmodifiable(_milik(id).reversed);
  }

  /// Satu rencana berdasarkan id (null kalau tidak ada).
  RencanaPerjalanan? cari(int idRencana) {
    for (final r in daftar) {
      if (r.id == idRencana) return r;
    }
    return null;
  }

  /// Buat rencana baru yang masih kosong. Hasilnya rencana tersebut.
  Future<RencanaPerjalanan> buat(String judul) async {
    final id = _idPengguna;
    if (id == null) throw _perluMasuk();
    final milik = _milik(id);
    final idBaru = milik.fold<int>(0, (m, r) => r.id > m ? r.id : m) + 1;
    final rencana = RencanaPerjalanan(
      id: idBaru,
      judul: judul.trim(),
      dibuatPada: DateTime.now(),
    );
    milik.add(rencana);
    await _simpan(id);
    return rencana;
  }

  /// Tambahkan destinasi ke sebuah rencana.
  /// Hasil: false kalau destinasi itu sudah ada di rencana tersebut.
  Future<bool> tambahDestinasi(int idRencana, ItemRencana baru) async {
    final id = _idPengguna;
    if (id == null) throw _perluMasuk();
    final milik = _milik(id);
    final i = milik.indexWhere((r) => r.id == idRencana);
    if (i < 0 || milik[i].berisi(baru.wisataId)) return false;
    milik[i] = milik[i].salin(item: [...milik[i].item, baru]);
    await _simpan(id);
    return true;
  }

  /// Hapus satu destinasi dari sebuah rencana.
  Future<void> hapusDestinasi(int idRencana, int wisataId) async {
    final id = _idPengguna;
    if (id == null) throw _perluMasuk();
    final milik = _milik(id);
    final i = milik.indexWhere((r) => r.id == idRencana);
    if (i < 0) return;
    milik[i] = milik[i].salin(
      item: milik[i].item.where((x) => x.wisataId != wisataId).toList(),
    );
    await _simpan(id);
  }

  /// Hapus seluruh rencana.
  Future<void> hapusRencana(int idRencana) async {
    final id = _idPengguna;
    if (id == null) throw _perluMasuk();
    _milik(id).removeWhere((r) => r.id == idRencana);
    await _simpan(id);
  }

  /// Lupakan isi memori supaya dibaca ulang dari penyimpanan (khusus tes).
  @visibleForTesting
  void muatUlang() => _perPengguna.clear();
}
