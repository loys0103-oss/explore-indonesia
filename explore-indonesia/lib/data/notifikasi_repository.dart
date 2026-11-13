import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/notifikasi.dart';
import '../utils/teks_notifikasi.dart';
import 'auth_repository.dart';
import 'penyimpanan_lokal.dart';

/// "Kotak surat" pemberitahuan untuk pengguna yang sedang masuk.
///
/// SEKARANG: notifikasi dibuat LOKAL oleh aplikasi (misal saat pesanan
/// dibuat atau pembayaran berhasil) dan disimpan di browser.
/// BELUM ada notifikasi dari server (push notification / real-time).
///
/// Setiap notifikasi menyimpan KODE jenis + DATA, sehingga teksnya selalu
/// disusun dalam bahasa aktif (lihat utils/teks_notifikasi.dart).
/// TODO: ganti dengan API Laravel.
class NotifikasiRepository extends ChangeNotifier {
  NotifikasiRepository._();
  static final NotifikasiRepository instance = NotifikasiRepository._();

  static const _kunciSimpan = 'notifikasi_v1';

  final List<Notifikasi> _semua = [];
  bool _dimuat = false;

  int? get _idPengguna => AuthRepository.instance.penggunaAktif?.id;

  void _muat() {
    if (_dimuat) return;
    _dimuat = true;
    final data = PenyimpananLokal.bacaJson(_kunciSimpan);
    if (data is List) {
      for (final n in data) {
        try {
          _semua.add(Notifikasi.fromJson(Map<String, dynamic>.from(n as Map)));
        } catch (_) {
          // catatan rusak dilewati
        }
      }
    }
    _migrasiNotifikasiLama();
  }

  /// Notifikasi lama (dibuat sebelum ada kode jenis) dikenali dari pola
  /// kalimatnya, lalu diberi kode + data. Notifikasi TIDAK dibuat ulang:
  /// id, waktu, status dibaca, dan teks aslinya tetap.
  void _migrasiNotifikasiLama() {
    var berubah = false;
    for (var i = 0; i < _semua.length; i++) {
      final n = _semua[i];
      if (n.kode != null) continue;
      final dikenali = kenaliNotifikasiLama(n);
      if (dikenali == null) continue;
      _semua[i] = n.denganKode(dikenali.$1, dikenali.$2);
      berubah = true;
    }
    if (berubah) _simpan();
  }

  void _simpan() => unawaited(
    PenyimpananLokal.simpanJson(
      _kunciSimpan,
      _semua.map((n) => n.toJson()).toList(),
    ),
  );

  /// Notifikasi milik pengguna yang sedang masuk, terbaru di atas.
  /// Pengguna baru otomatis mendapat satu pesan sambutan.
  List<Notifikasi> milikSaya() {
    _muat();
    final id = _idPengguna;
    if (id == null) return [];
    _tambahTanpaUmumkan(
      userId: id,
      kategori: KategoriNotifikasi.informasiAplikasi,
      kode: 'sambutan',
      data: const {},
      kunci: 'sambutan',
    );
    final hasil = _semua.where((n) => n.userId == id).toList()
      ..sort((a, b) => b.waktu.compareTo(a.waktu));
    return hasil;
  }

  int get jumlahBelumDibaca => milikSaya().where((n) => !n.sudahDibaca).length;

  /// Tambah notifikasi berjenis [kode] (lihat daftar kode di
  /// utils/teks_notifikasi.dart) dengan [data] untuk menyusun teksnya.
  /// Kalau [kunci] sudah pernah dipakai pengguna itu, tidak ditambah lagi.
  void tambah({
    required int userId,
    required KategoriNotifikasi kategori,
    required String kode,
    required Map<String, String> data,
    int? pemesananId,
    String? kunci,
  }) {
    final ditambah = _tambahTanpaUmumkan(
      userId: userId,
      kategori: kategori,
      kode: kode,
      data: data,
      pemesananId: pemesananId,
      kunci: kunci,
    );
    // Diumumkan sesudah layar selesai digambar, karena tambah() bisa
    // dipanggil saat halaman sedang dibuat.
    if (ditambah) scheduleMicrotask(notifyListeners);
  }

  bool _tambahTanpaUmumkan({
    required int userId,
    required KategoriNotifikasi kategori,
    required String kode,
    required Map<String, String> data,
    int? pemesananId,
    String? kunci,
  }) {
    _muat();
    if (kunci != null &&
        _semua.any((n) => n.userId == userId && n.kunci == kunci)) {
      return false;
    }
    // Teks cadangan (dua bahasa) ikut disimpan, untuk berjaga-jaga kalau
    // suatu saat kode ini tidak dikenali (misal dibaca aplikasi lama).
    final id = teksTemplat(kode, data, inggris: false);
    final en = teksTemplat(kode, data, inggris: true);
    final idBaru = _semua.fold(0, (m, n) => n.id > m ? n.id : m) + 1;
    _semua.add(
      Notifikasi(
        id: idBaru,
        userId: userId,
        kategori: kategori,
        judul: id?.judul ?? kode,
        isi: id?.isi ?? '',
        judulEn: en?.judul,
        isiEn: en?.isi,
        waktu: DateTime.now(),
        pemesananId: pemesananId,
        kunci: kunci,
        kode: kode,
        data: data,
      ),
    );
    _simpan();
    return true;
  }

  void tandaiDibaca(int id) {
    _muat();
    final i = _semua.indexWhere((n) => n.id == id);
    if (i < 0 || _semua[i].sudahDibaca) return;
    _semua[i] = _semua[i].tandaiDibaca();
    _simpan();
    notifyListeners();
  }

  void tandaiSemuaDibaca() {
    _muat();
    final id = _idPengguna;
    var berubah = false;
    for (var i = 0; i < _semua.length; i++) {
      if (_semua[i].userId == id && !_semua[i].sudahDibaca) {
        _semua[i] = _semua[i].tandaiDibaca();
        berubah = true;
      }
    }
    if (!berubah) return;
    _simpan();
    notifyListeners();
  }

  /// STRUKTUR untuk integrasi notifikasi server (belum dipanggil di mana
  /// pun karena API Laravel belum ada). Notifikasi dari server digabung
  /// dengan notifikasi lokal tanpa dobel (dicocokkan lewat sumber + id).
  /// TODO: ganti dengan API Laravel (ambil daftar notifikasi pengguna).
  void gabungkanDariServer(List<Notifikasi> dariServer) {
    _muat();
    for (final n in dariServer) {
      final sudahAda = _semua.any(
        (x) => x.sumber == SumberNotifikasi.server && x.id == n.id,
      );
      if (!sudahAda) _semua.add(n);
    }
    _simpan();
    notifyListeners();
  }

  /// Kosongkan semua (khusus tes).
  @visibleForTesting
  void bersihkan() {
    _semua.clear();
    _dimuat = true;
    unawaited(PenyimpananLokal.hapus(_kunciSimpan));
  }

  /// Lupakan isi memori supaya dibaca ulang dari penyimpanan (tes refresh).
  @visibleForTesting
  void muatUlang() {
    _semua.clear();
    _dimuat = false;
  }
}
