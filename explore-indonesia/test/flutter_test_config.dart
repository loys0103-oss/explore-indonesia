// File ini otomatis dijalankan Flutter SEBELUM setiap file tes.
// (Nama file "flutter_test_config.dart" memang khusus; jangan diganti.)
//
// Gunanya: aplikasi sungguhan mengambil data dari API Laravel, tetapi tes
// tidak boleh bergantung pada server yang menyala. Jadi untuk semua tes:
// - data wisata (termasuk ulasan, aktivitas, kuliner) -> data contoh
// - metode pembayaran -> data contoh
// - pengumuman dari admin -> tidak diambil
// - akun (login/daftar/profil) -> akun lokal
// - favorit -> disimpan di browser
// - pemesanan -> alur lokal lama (jenis tiket Dewasa/Anak)
// Tes yang khusus menguji API memakai pengirim palsu (MockClient), lihat
// wisata_api_test.dart dan langkah234_api_test.dart.
import 'dart:async';

import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/favorit_repository.dart';
import 'package:explore_indonesia/data/notifikasi_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/pesanan_server_repository.dart';
import 'package:explore_indonesia/data/sumber_metode_pembayaran.dart';
import 'package:explore_indonesia/data/sumber_wisata.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  WisataRepository.sumber = SumberWisataLokal();
  PemesananRepository.sumberMetode = SumberMetodeLokal();
  NotifikasiRepository.ambilPengumuman = null;
  AuthRepository.pakaiApi = false; // akun contoh lokal (Sarah / jelajah123)
  FavoritRepository.pakaiApi = false; // favorit disimpan di browser
  PesananServerRepository.pakaiApi = false; // alur pemesanan lokal lama
  await testMain();
}
