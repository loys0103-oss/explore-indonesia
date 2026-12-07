import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/data_offline.dart';
import '../models/pesanan_server.dart';
import '../utils/bahasa.dart';
import 'api_client.dart';
import 'auth_repository.dart';
import 'pemesanan_repository.dart' show PemesananException;
import 'penyimpanan_lokal.dart';
import 'pesanan_server_repository.dart';
import 'status_koneksi.dart';
import 'wisata_repository.dart';

/// Kesalahan saat mengunduh / menyinkronkan data offline.
/// [pesan] sudah berupa kalimat untuk pengguna.
class OfflineException implements Exception {
  const OfflineException(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}

/// Hasil tombol "Perbarui Data" / sinkronisasi otomatis.
class HasilSinkron {
  const HasilSinkron({
    required this.berhasil,
    required this.gagal,
    required this.waktu,
  });

  final int berhasil; // jumlah destinasi + e-tiket yang berhasil diperbarui
  final int gagal; // yang gagal (data lama tetap disimpan)
  final DateTime waktu;
}

/// Langkah unduhan: [nilai] 0.0–1.0 untuk indikator progres, [teks] untuk
/// keterangan di bawahnya.
typedef LaporProgres = void Function(double nilai, String teks);

/// "Lemari arsip" Mode Perjalanan Offline.
///
/// Menyimpan salinan info destinasi, rencana perjalanan (pesanan), dan
/// e-tiket di penyimpanan lokal (localStorage di Chrome), sehingga:
/// - tetap bisa dibuka tanpa internet,
/// - tetap ada setelah halaman di-refresh atau browser ditutup.
///
/// Arsip dipisah PER AKUN (kunci `offline_perjalanan_v1_<id pengguna>`),
/// jadi e-tiket satu akun tidak terlihat oleh akun lain di perangkat yang
/// sama. Kata sandi, token, email, dan nomor HP tidak ikut disimpan.
///
/// Database utama (Supabase/Laravel) TIDAK diubah: semua data hanya dibaca
/// dari API yang sudah ada.
class OfflineRepository extends ChangeNotifier {
  OfflineRepository._() {
    AuthRepository.instance.addListener(_akunMungkinBerubah);
  }

  static final OfflineRepository instance = OfflineRepository._();

  static const _awalanKunci = 'offline_perjalanan_v1_';

  /// Status pesanan yang punya e-tiket (sama dengan server).
  static const _statusBerTiket = {'Dikonfirmasi', 'Selesai'};

  String? _kunciDimuat;
  List<DestinasiOffline> _destinasi = [];
  List<TiketOffline> _tiket = [];
  DateTime? _terakhirSinkron;
  bool _sedangSinkron = false;

  // ---------------- Baca ----------------

  /// Destinasi tersimpan (terbaru diunduh paling atas).
  List<DestinasiOffline> get destinasi {
    _pastikanDimuat();
    return List.unmodifiable(_destinasi);
  }

  /// E-tiket tersimpan (terbaru disimpan paling atas).
  List<TiketOffline> get tiket {
    _pastikanDimuat();
    return List.unmodifiable(_tiket);
  }

  /// Waktu sinkronisasi terakhir yang berhasil (null = belum pernah).
  DateTime? get terakhirSinkron {
    _pastikanDimuat();
    return _terakhirSinkron;
  }

  bool get sedangSinkron => _sedangSinkron;

  bool get kosong => destinasi.isEmpty && tiket.isEmpty;

  bool sudahDiunduh(int destinasiId) =>
      destinasi.any((d) => d.id == destinasiId);

  bool tiketTersimpan(int pesananId) =>
      tiket.any((t) => t.pesananId == pesananId);

  DestinasiOffline? cariDestinasi(int id) {
    for (final d in destinasi) {
      if (d.id == id) return d;
    }
    return null;
  }

  TiketOffline? cariTiket(int pesananId) {
    for (final t in tiket) {
      if (t.pesananId == pesananId) return t;
    }
    return null;
  }

  /// E-tiket tersimpan milik satu destinasi.
  List<TiketOffline> tiketUntuk(DestinasiOffline d) => [
    for (final t in tiket)
      if (t.destinasiId == d.id ||
          (t.destinasiId == null && t.destinasi == d.nama))
        t,
  ];

  /// Perkiraan ukuran penyimpanan yang dipakai (byte).
  int get ukuranByte {
    _pastikanDimuat();
    final teks = PenyimpananLokal.bacaTeks(_kunci);
    return teks == null ? 0 : utf8.encode(teks).length;
  }

  // ---------------- Unduh ----------------

  /// "Download untuk Offline" untuk satu destinasi: info destinasi,
  /// rencana perjalanan (pesanan pengguna), dan e-tiketnya (kalau ada).
  Future<DestinasiOffline> unduhDestinasi(
    int destinasiId, {
    LaporProgres? progres,
  }) async {
    _pastikanOnline();
    _pastikanDimuat();
    final lama = cariDestinasi(destinasiId);

    progres?.call(
      0.15,
      tr('Mengambil info destinasi...', 'Fetching destination info...'),
    );
    final detail = await _ambil(
      () => WisataRepository().ambilDetailLengkap(destinasiId),
    );
    if (detail == null) {
      throw OfflineException(
        tr(
          'Destinasi tidak ditemukan atau sedang tidak aktif.',
          'Destination not found or currently inactive.',
        ),
      );
    }

    progres?.call(
      0.5,
      tr('Mengambil rencana perjalanan...', 'Fetching trip plans...'),
    );
    final pesanan = await _pesananUntuk(destinasiId);
    final rencana = pesanan == null
        ? (lama?.rencana ?? const <RencanaOffline>[])
        : [for (final p in pesanan) RencanaOffline.dariPesanan(p)];

    // E-tiket yang sudah diterbitkan server ikut disimpan.
    final berTiket = [
      for (final p in pesanan ?? const <PesananServer>[])
        if (_statusBerTiket.contains(p.status)) p,
    ];
    for (var i = 0; i < berTiket.length; i++) {
      progres?.call(
        0.6 + 0.3 * (i / berTiket.length),
        tr('Menyimpan e-tiket...', 'Saving e-tickets...'),
      );
      try {
        await _simpanTiketDariServer(berTiket[i], beriTahu: false);
      } on OfflineException {
        // satu e-tiket gagal tidak menggagalkan unduhan destinasi
      }
    }

    final sekarang = DateTime.now();
    final baru = DestinasiOffline.dariWisata(
      detail.wisata,
      namaKategori: detail.namaKategori,
      rencana: rencana,
      diunduhPada: lama?.diunduhPada ?? sekarang,
      diperbaruiPada: sekarang,
    );
    _destinasi = [baru, ..._destinasi.where((d) => d.id != destinasiId)];
    await _simpan();
    progres?.call(1, tr('Tersimpan', 'Saved'));
    notifyListeners();
    return baru;
  }

  /// Simpan e-tiket satu pesanan (dari halaman E-Tiket atau daftar pesanan).
  /// Hanya e-tiket yang benar-benar diterbitkan server yang bisa disimpan.
  Future<TiketOffline> simpanTiket(PesananServer pesanan) async {
    _pastikanOnline();
    _pastikanDimuat();
    return _simpanTiketDariServer(pesanan, beriTahu: true);
  }

  Future<TiketOffline> _simpanTiketDariServer(
    PesananServer pesanan, {
    required bool beriTahu,
  }) async {
    final ETiketServer dariServer;
    try {
      dariServer = await PesananServerRepository.instance.ambilETiket(
        pesanan.id,
      );
    } on PemesananException catch (e) {
      throw OfflineException(e.pesan);
    }
    final lama = cariTiket(pesanan.id);
    final sekarang = DateTime.now();
    final baru = TiketOffline.dariServer(
      dariServer,
      pesananId: pesanan.id,
      destinasiId: pesanan.destinasiId,
      disimpanPada: lama?.disimpanPada ?? sekarang,
      diverifikasiPada: sekarang,
    );
    _tiket = [baru, ..._tiket.where((t) => t.pesananId != pesanan.id)];
    await _simpan();
    if (beriTahu) notifyListeners();
    return baru;
  }

  // ---------------- Hapus ----------------

  /// "Hapus Unduhan" satu destinasi. E-tiket destinasi itu ikut dihapus.
  Future<void> hapusDestinasi(int destinasiId) async {
    _pastikanDimuat();
    final d = cariDestinasi(destinasiId);
    if (d == null) return;
    final milik = tiketUntuk(d).map((t) => t.pesananId).toSet();
    _destinasi = _destinasi.where((x) => x.id != destinasiId).toList();
    _tiket = _tiket.where((t) => !milik.contains(t.pesananId)).toList();
    await _simpan();
    notifyListeners();
  }

  /// Hapus salinan satu e-tiket.
  Future<void> hapusTiket(int pesananId) async {
    _pastikanDimuat();
    _tiket = _tiket.where((t) => t.pesananId != pesananId).toList();
    await _simpan();
    notifyListeners();
  }

  /// Hapus semua unduhan milik akun ini.
  Future<void> hapusSemua() async {
    _pastikanDimuat();
    _destinasi = [];
    _tiket = [];
    _terakhirSinkron = null;
    await PenyimpananLokal.hapus(_kunci);
    notifyListeners();
  }

  // ---------------- Sinkronisasi ----------------

  /// "Perbarui Data": samakan semua salinan dengan data terbaru server.
  ///
  /// Yang gagal (mis. server mati) TIDAK dihapus: salinan lama tetap ada.
  /// Status e-tiket SELALU mengikuti jawaban server; aplikasi tidak pernah
  /// membuatnya "Berlaku" sendiri.
  Future<HasilSinkron> perbaruiSemua() async {
    _pastikanOnline();
    _pastikanDimuat();
    if (_sedangSinkron) {
      throw OfflineException(
        tr(
          'Sinkronisasi sedang berjalan. Tunggu sebentar.',
          'Sync is already running. Please wait.',
        ),
      );
    }
    _sedangSinkron = true;
    notifyListeners();
    var berhasil = 0;
    var gagal = 0;
    try {
      // Lupakan data yang diingat di memori supaya benar-benar mengambil
      // data terbaru dari server.
      WisataRepository.muatUlang();
      for (final d in List.of(_destinasi)) {
        try {
          await unduhDestinasi(d.id);
          berhasil++;
        } on OfflineException {
          gagal++;
        }
      }
      for (final t in List.of(_tiket)) {
        if (await _periksaTiket(t)) {
          berhasil++;
        } else {
          gagal++;
        }
      }
      final waktu = DateTime.now();
      if (gagal == 0 || berhasil > 0) _terakhirSinkron = waktu;
      await _simpan();
      return HasilSinkron(berhasil: berhasil, gagal: gagal, waktu: waktu);
    } finally {
      _sedangSinkron = false;
      notifyListeners();
    }
  }

  /// Cek ulang satu e-tiket ke server. true = status berhasil dicek.
  Future<bool> _periksaTiket(TiketOffline t) async {
    final pesanan = PesananServer(
      id: t.pesananId,
      kode: t.kode,
      destinasi: t.destinasi,
      destinasiId: t.destinasiId,
      tglPesan: t.disimpanPada,
      tglKunjung: t.tglKunjung,
      tanggalKunjungan: t.tanggalKunjungan,
      jumlah: t.jumlah,
      hargaSatuan: 0,
      kodePromo: null,
      diskon: 0,
      biayaAdmin: 0,
      total: 0,
      metode: '',
      status: t.status,
      nama: t.nama,
      email: '',
      hp: '',
    );
    try {
      await _simpanTiketDariServer(pesanan, beriTahu: false);
      return true;
    } on OfflineException {
      // Server menolak memberi e-tiket. Tanyakan status pesanannya:
      // kalau server menjawab (mis. "Dibatalkan"), salinan ikut status itu.
      // Kalau server tidak bisa dihubungi, salinan lama dibiarkan.
      try {
        final terbaru = await PesananServerRepository.instance.ambil(
          t.pesananId,
        );
        if (!terbaru.punyaETiket) {
          _tiket = [
            for (final x in _tiket)
              x.pesananId == t.pesananId
                  ? x.denganStatusServer(terbaru.status, DateTime.now())
                  : x,
          ];
          return true;
        }
      } on PemesananException {
        // tetap pakai status terakhir yang diketahui
      }
      return false;
    }
  }

  // ---------------- Bantuan ----------------

  /// Pesanan pengguna untuk satu destinasi. null = tidak bisa diambil
  /// (belum login, mode lokal, atau server bermasalah).
  Future<List<PesananServer>?> _pesananUntuk(int destinasiId) async {
    if (!PesananServerRepository.pakaiApi ||
        !AuthRepository.instance.sudahMasuk ||
        ApiClient.token == null) {
      return null;
    }
    try {
      final semua = await PesananServerRepository.instance.muatSemua();
      return [
        for (final p in semua)
          if (p.destinasiId == destinasiId) p,
      ];
    } on PemesananException {
      return null;
    }
  }

  /// Jalankan permintaan ke server; error server -> [OfflineException].
  Future<T> _ambil<T>(Future<T> Function() minta) async {
    try {
      return await minta();
    } on ApiException catch (e) {
      throw OfflineException(e.pesan);
    }
  }

  void _pastikanOnline() {
    if (!StatusKoneksi.instance.online) {
      throw OfflineException(
        tr(
          'Anda sedang offline. Sambungkan internet untuk mengunduh atau memperbarui data.',
          'You are offline. Connect to the internet to download or update data.',
        ),
      );
    }
  }

  String get _kunci {
    final id = AuthRepository.instance.penggunaAktif?.id;
    return '$_awalanKunci${id ?? 'tamu'}';
  }

  /// Baca arsip dari penyimpanan lokal (sekali per akun).
  void _pastikanDimuat() {
    final kunci = _kunci;
    if (_kunciDimuat == kunci) return;
    _kunciDimuat = kunci;
    _destinasi = [];
    _tiket = [];
    _terakhirSinkron = null;
    final json = PenyimpananLokal.bacaJson(kunci);
    if (json is! Map) return;
    try {
      _destinasi = [
        for (final d in json['destinasi'] as List? ?? const [])
          if (d is Map) DestinasiOffline.fromJson(Map<String, dynamic>.from(d)),
      ];
      _tiket = [
        for (final t in json['tiket'] as List? ?? const [])
          if (t is Map) TiketOffline.fromJson(Map<String, dynamic>.from(t)),
      ];
      final s = json['terakhirSinkron'];
      _terakhirSinkron = s is String ? DateTime.tryParse(s) : null;
    } catch (_) {
      // Arsip rusak: anggap kosong (tidak membuat aplikasi error).
      _destinasi = [];
      _tiket = [];
    }
  }

  Future<void> _simpan() => PenyimpananLokal.simpanJson(_kunci, {
    'destinasi': [for (final d in _destinasi) d.toJson()],
    'tiket': [for (final t in _tiket) t.toJson()],
    'terakhirSinkron': _terakhirSinkron?.toIso8601String(),
  });

  void _akunMungkinBerubah() {
    if (_kunciDimuat != null && _kunciDimuat != _kunci) {
      _kunciDimuat = null; // baca ulang arsip akun yang baru
      notifyListeners();
    }
  }

  /// Lupakan isi memori (khusus tes).
  @visibleForTesting
  void bersihkan() {
    _kunciDimuat = null;
    _destinasi = [];
    _tiket = [];
    _terakhirSinkron = null;
    _sedangSinkron = false;
  }
}
