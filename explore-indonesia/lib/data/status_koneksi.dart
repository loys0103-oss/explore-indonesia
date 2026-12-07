import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// "Penjaga sinyal": tahu apakah perangkat sedang tersambung ke jaringan.
///
/// Di Chrome, nilainya dari browser (navigator.onLine): berubah otomatis
/// saat Wi-Fi/kabel dimatikan atau dinyalakan lagi. Di Android/iOS, dari
/// status Wi-Fi/data seluler.
///
/// Dipakai Mode Perjalanan Offline untuk:
/// - menampilkan "Anda Sedang Offline",
/// - memberi tahu saat koneksi kembali, lalu menyinkronkan data tersimpan.
class StatusKoneksi extends ChangeNotifier {
  StatusKoneksi._();

  static final StatusKoneksi instance = StatusKoneksi._();

  bool _online = true;
  StreamSubscription<List<ConnectivityResult>>? _langganan;
  final List<VoidCallback> _saatKembaliOnline = [];

  /// true = ada jaringan, false = sedang offline.
  bool get online => _online;

  /// Mulai memantau jaringan. Dipanggil sekali di main().
  /// (Tidak dipanggil di tes; tes mengatur status lewat [atur].)
  Future<void> mulai() async {
    if (_langganan != null) return;
    final koneksi = Connectivity();
    try {
      atur(_adaJaringan(await koneksi.checkConnectivity()));
      _langganan = koneksi.onConnectivityChanged.listen(
        (hasil) => atur(_adaJaringan(hasil)),
      );
    } catch (_) {
      // Perangkat tidak bisa memberi status jaringan: anggap online,
      // supaya aplikasi tetap berjalan seperti biasa.
    }
  }

  static bool _adaJaringan(List<ConnectivityResult> hasil) =>
      hasil.any((h) => h != ConnectivityResult.none);

  /// Ubah status (dipanggil pemantau jaringan, atau tes).
  void atur(bool online) {
    if (online == _online) return;
    final tadinyaOffline = !_online;
    _online = online;
    notifyListeners();
    if (tadinyaOffline && online) {
      for (final aksi in List.of(_saatKembaliOnline)) {
        aksi();
      }
    }
  }

  /// Daftarkan [aksi] yang dijalankan setiap kali koneksi kembali.
  void saatKembaliOnline(VoidCallback aksi) => _saatKembaliOnline.add(aksi);

  void hapusAksi(VoidCallback aksi) => _saatKembaliOnline.remove(aksi);

  /// Kembalikan ke keadaan awal (khusus tes).
  @visibleForTesting
  void setelUlang() {
    _online = true;
    _saatKembaliOnline.clear();
  }
}
