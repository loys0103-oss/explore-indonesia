// Alat bantu untuk tes tampilan.
import 'package:explore_indonesia/rute.dart';
import 'package:flutter/material.dart';

/// Membuka aplikasi LANGSUNG di halaman tertentu (khusus tes).
///
/// Aplikasi sungguhan selalu dimulai dari Splash (lihat Rute.ruteAwal).
/// Untuk tes, kita lewati Splash supaya bisa menguji satu halaman saja.
Widget aplikasiDi(String rute) => aplikasiDenganTumpukan([(rute, null)]);

/// Membuka aplikasi dengan beberapa halaman bertumpuk sekaligus,
/// misal [(Rute.beranda, null), (Rute.detail, 1)] = Beranda lalu Detail id 1.
Widget aplikasiDenganTumpukan(List<(String, Object?)> tumpukan) => MaterialApp(
  routes: Rute.semua,
  onGenerateInitialRoutes: (_) => [
    for (final (rute, argumen) in tumpukan)
      MaterialPageRoute(
        builder: Rute.semua[rute]!,
        settings: RouteSettings(name: rute, arguments: argumen),
      ),
  ],
);
