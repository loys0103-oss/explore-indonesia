import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/wisata.dart';
import 'api_client.dart';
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
///
/// Ada dua cara kerja (dipilih lewat [pakaiApi]):
/// - API (dipakai aplikasi): favorit disimpan di tabel `favorit` Laravel
///   (GET/POST/DELETE /api/akun/favorit, butuh token login). Jadi favorit
///   tetap ada walaupun aplikasi dibuka ulang atau login dari komputer lain.
/// - Lokal (khusus tes otomatis): disimpan di browser.
class FavoritRepository extends ChangeNotifier {
  FavoritRepository._() {
    // Ganti akun / keluar -> lupakan favorit akun sebelumnya.
    AuthRepository.instance.addListener(_akunBerubah);
  }
  static final FavoritRepository instance = FavoritRepository._();

  /// true = favorit lewat API Laravel. false = disimpan di browser (tes).
  static bool pakaiApi = true;

  static const _jedaJaringan = Duration(milliseconds: 300);

  int? get _idPengguna => AuthRepository.instance.penggunaAktif?.id;

  static AuthException _perluMasuk() => AuthException(
    tr(
      'Masuk ke akunmu dulu untuk menyimpan favorit.',
      'Please log in first to save favorites.',
    ),
    perluMasuk: true,
  );

  // ============================================================ mode API

  /// id destinasi favorit dari server, urutan terbaru dulu.
  /// null = belum diambil.
  Set<int>? _idServer;

  /// Pemilik [_idServer] (id pengguna).
  int? _pemilik;

  Future<void>? _sedangMuat;
  DateTime? _gagalPada;

  /// Bertambah setiap kali tombol hati ditekan. Dipakai untuk mengabaikan
  /// jawaban server yang sudah basi (diminta SEBELUM hati ditekan).
  int _versi = 0;

  /// Perubahan (tambah/hapus) dikirim ke server satu per satu, berurutan,
  /// supaya menekan hati berkali-kali dengan cepat tidak tertukar urutannya.
  Future<void> _antrian = Future.value();

  void _akunBerubah() {
    if (_idPengguna == _pemilik) return;
    _pemilik = _idPengguna;
    _idServer = null;
    _gagalPada = null;
  }

  /// Favorit yang sudah diketahui. Kalau belum pernah diambil, mulai
  /// mengambil dari server di belakang layar (tombol hati ikut berubah
  /// sendiri setelah datanya datang).
  Set<int>? _milikServer() {
    _akunBerubah();
    if (_pemilik == null) return null;
    final baruGagal =
        _gagalPada != null &&
        DateTime.now().difference(_gagalPada!) < const Duration(seconds: 10);
    if (_idServer == null && !baruGagal) {
      unawaited(_muatDariServer().catchError((_) {}));
    }
    return _idServer;
  }

  /// Ambil daftar favorit dari server (GET /akun/favorit).
  Future<void> _muatDariServer() => _sedangMuat ??= () async {
    final pemilik = _pemilik;
    try {
      // Tunggu perubahan yang masih dikirim, supaya hasilnya tidak basi.
      await _antrian;
      final versi = _versi;
      final json = await ApiClient.ambil('/akun/favorit');
      if (_pemilik != pemilik) return; // akun sudah berganti
      if (_versi != versi && _idServer != null) return; // sudah basi
      final baru = <int>{
        if (json is List)
          for (final f in json)
            if (f is Map && f['destinasi_id'] is num)
              (f['destinasi_id'] as num).toInt(),
      };
      final berubah =
          _idServer == null ||
          !listEquals(_idServer!.toList(), baru.toList());
      _idServer = baru;
      _gagalPada = null;
      if (berubah) notifyListeners();
    } on ApiException catch (e) {
      _gagalPada = DateTime.now();
      if (e.kodeStatus == 401) {
        await AuthRepository.instance.akhiriSesi(e.pesan);
      }
      rethrow;
    } finally {
      _sedangMuat = null;
    }
  }();

  Future<bool> _ubahApi(int idPengguna, int wisataId) async {
    if (_idServer == null) {
      try {
        await _muatDariServer();
      } on ApiException catch (e) {
        throw AuthException(e.pesan);
      }
    }
    final jadiFavorit = !_idServer!.contains(wisataId);

    // Langsung ubah tampilan (tidak menunggu server), lalu kirim ke server.
    void terapkan(bool favorit) {
      _versi++;
      final lama = _idServer ?? <int>{};
      _idServer = favorit
          ? {wisataId, ...lama} // terbaru di depan
          : ({...lama}..remove(wisataId));
      notifyListeners();
    }

    terapkan(jadiFavorit);
    final kerja = _antrian.then(
      (_) => jadiFavorit
          ? ApiClient.kirim('/akun/favorit', {'destinasi_id': wisataId})
          : ApiClient.hapus('/akun/favorit/$wisataId'),
    );
    _antrian = kerja.then((_) {}, onError: (_) {});
    try {
      await kerja;
    } on ApiException catch (e) {
      // Gagal: kembalikan tampilan seperti semula.
      if (_pemilik == idPengguna) terapkan(!jadiFavorit);
      if (e.kodeStatus == 401) {
        await AuthRepository.instance.akhiriSesi(e.pesan);
      }
      throw AuthException(e.pesan);
    }
    return jadiFavorit;
  }

  // ========================================================== mode lokal

  // id wisata favorit, dikelompokkan per pengguna.
  final Map<int, Set<int>> _favoritPerPengguna = {};

  static String _kunci(int idPengguna) => 'favorit_$idPengguna';

  /// Favorit milik seorang pengguna. Dibaca dari penyimpanan lokal
  /// (tetap ada setelah refresh); kalau belum pernah disimpan, pakai
  /// data contoh.
  Set<int> _milikLokal(int idPengguna) =>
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

  // ===================================================== dipakai halaman

  Set<int>? _milik() {
    if (pakaiApi) return _milikServer();
    final id = _idPengguna;
    return id == null ? null : _milikLokal(id);
  }

  /// Apakah wisata ini sudah difavoritkan pengguna yang sedang masuk?
  bool apakahFavorit(int wisataId) => _milik()?.contains(wisataId) ?? false;

  /// Jumlah favorit pengguna yang sedang masuk (untuk angka di Profil).
  int get jumlah => _milik()?.length ?? 0;

  /// Tambah/hapus favorit. Hasil: true = sekarang jadi favorit.
  /// Belum masuk -> [AuthException] dengan `perluMasuk = true`.
  Future<bool> ubah(int wisataId) async {
    final id = _idPengguna;
    if (id == null) throw _perluMasuk();
    if (pakaiApi) {
      _akunBerubah();
      return _ubahApi(id, wisataId);
    }
    final daftar = _milikLokal(id);
    final jadiFavorit = !daftar.contains(wisataId);
    jadiFavorit ? daftar.add(wisataId) : daftar.remove(wisataId);
    await PenyimpananLokal.simpanJson(_kunci(id), daftar.toList());
    notifyListeners(); // umumkan ke semua halaman yang mendengarkan
    return jadiFavorit;
  }

  /// Daftar wisata favorit pengguna yang sedang masuk (terbaru dulu).
  /// Di mode API, daftar selalu diambil baru dari server; melempar
  /// [ApiException] kalau gagal.
  /// Data wisatanya diambil dari sumber yang sama dengan Beranda/Jelajah,
  /// jadi hanya destinasi berstatus Aktif yang tampil.
  Future<List<Wisata>> ambilDaftar() async {
    final id = _idPengguna;
    if (id == null) return [];
    if (!pakaiApi) {
      await Future.delayed(_jedaJaringan);
      final daftar = _milikLokal(id);
      final semua = await WisataRepository().ambilSemua();
      return semua.where((w) => daftar.contains(w.id)).toList();
    }
    _akunBerubah();
    await _muatDariServer();
    final daftar = _idServer ?? const <int>{};
    final semua = await WisataRepository().ambilSemua();
    final perId = {for (final w in semua) w.id: w};
    return [
      for (final idWisata in daftar)
        if (perId[idWisata] != null) perId[idWisata]!,
    ];
  }

  /// Lupakan isi memori supaya dibaca ulang dari penyimpanan / server
  /// (meniru halaman di-refresh, khusus tes).
  @visibleForTesting
  void muatUlang() {
    _favoritPerPengguna.clear();
    _idServer = null;
    _pemilik = null;
    _gagalPada = null;
  }
}
