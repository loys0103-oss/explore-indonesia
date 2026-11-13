import 'package:flutter/foundation.dart';

import '../models/preferensi.dart';
import 'penyimpanan_lokal.dart';

/// "Petugas" pengaturan tampilan: bahasa & mata uang.
///
/// Disimpan di penyimpanan lokal browser, jadi pilihan tetap ada setelah
/// halaman di-refresh. Pengaturan ini milik perangkat (bukan akun), seperti
/// pengaturan bahasa di HP.
class PreferensiRepository extends ChangeNotifier {
  PreferensiRepository._();
  static final PreferensiRepository instance = PreferensiRepository._();

  static const _kunciBahasa = 'pref_bahasa';
  static const _kunciMataUang = 'pref_mata_uang';

  /// Kurs PERKIRAAN untuk tampilan USD: Rp 16.000 = US$1.
  /// TODO: ganti dengan API Laravel (kurs harian dari server).
  static const rupiahPerUsd = 16000;

  Bahasa? _bahasa;
  MataUang? _mataUang;

  Bahasa get bahasa =>
      _bahasa ??= Bahasa.dariKode(PenyimpananLokal.bacaTeks(_kunciBahasa));

  MataUang get mataUang => _mataUang ??= MataUang.dariKode(
    PenyimpananLokal.bacaTeks(_kunciMataUang),
  );

  bool get inggris => bahasa == Bahasa.inggris;

  /// Simpan pilihan baru lalu umumkan ke semua halaman.
  Future<void> simpan({
    required Bahasa bahasa,
    required MataUang mataUang,
  }) async {
    _bahasa = bahasa;
    _mataUang = mataUang;
    await PenyimpananLokal.simpanTeks(_kunciBahasa, bahasa.kode);
    await PenyimpananLokal.simpanTeks(_kunciMataUang, mataUang.kode);
    notifyListeners();
  }

  /// Lupakan pilihan di memori supaya dibaca ulang dari penyimpanan
  /// (dipakai di tes untuk meniru halaman di-refresh).
  @visibleForTesting
  void muatUlang() {
    _bahasa = null;
    _mataUang = null;
  }
}
