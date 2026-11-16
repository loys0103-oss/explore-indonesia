// File ini otomatis dijalankan Flutter SEBELUM setiap file tes.
// (Nama file "flutter_test_config.dart" memang khusus; jangan diganti.)
//
// Gunanya: aplikasi sungguhan mengambil data wisata dari API Laravel,
// tetapi tes tidak boleh bergantung pada server yang menyala. Jadi untuk
// semua tes, sumber data wisata dikembalikan ke data contoh (cara lama).
// Tes yang khusus menguji API memakai pengirim palsu (lihat
// wisata_api_test.dart).
import 'dart:async';

import 'package:explore_indonesia/data/sumber_wisata.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  WisataRepository.sumber = SumberWisataLokal();
  await testMain();
}
