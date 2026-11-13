import 'package:flutter/material.dart';

/// Ukuran yang dipakai berulang: jarak, lengkungan sudut, dan bayangan.
///
/// Perumpamaan: ini seperti "penggaris" aplikasi. Semua halaman memakai
/// penggaris yang sama supaya jarak dan sudut kartunya seragam.
class AppUkuran {
  // Jarak tepi kiri-kanan halaman (desain: 16px dari tepi layar 390px).
  static const tepiHalaman = 16.0;

  // Lengkungan sudut (radius).
  static const sudutKecil = 8.0; // label/chip kecil
  static const sudutSedang = 14.0; // tombol & kotak isian
  static const sudutBesar = 20.0; // kartu wisata

  // Bayangan lembut di bawah kartu, seperti di desain.
  static List<BoxShadow> get bayanganKartu => [
    BoxShadow(
      color: const Color(0xFF0B1C30).withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
}
