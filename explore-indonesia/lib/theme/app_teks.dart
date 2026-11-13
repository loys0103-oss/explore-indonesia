import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Gaya tulisan siap pakai, sesuai desain.
///
/// PENTING untuk pemula:
/// Jangan menebalkan teks dengan `Theme.of(context).textTheme.xxx?.copyWith(fontWeight: ...)`.
/// Paket google_fonts memberi nama font sesuai ketebalannya (misal
/// "PlusJakartaSans_regular"). Kalau ketebalan diubah belakangan dengan
/// copyWith, file font tebalnya tidak pernah diunduh sehingga teks tetap tipis.
/// Jadi selalu pakai gaya dari class ini. Mengganti WARNA dengan copyWith boleh.
class AppTeks {
  // ---------- Plus Jakarta Sans (judul & teks utama) ----------
  static TextStyle jakarta(
    double ukuran, {
    FontWeight tebal = FontWeight.w400,
    Color warna = AppColors.teks,
    double? tinggiBaris,
  }) => GoogleFonts.plusJakartaSans(
    fontSize: ukuran,
    fontWeight: tebal,
    color: warna,
    height: tinggiBaris,
  );

  // ---------- Inter (teks kecil) ----------
  static TextStyle inter(
    double ukuran, {
    FontWeight tebal = FontWeight.w400,
    Color warna = AppColors.pudar,
  }) => GoogleFonts.inter(fontSize: ukuran, fontWeight: tebal, color: warna);

  // ---------- Gaya bernama (dipakai di banyak halaman) ----------

  /// "Temukan Destinasi Impianmu", "Buat Akun"
  static TextStyle get judulBesar => jakarta(
    28,
    tebal: FontWeight.w800,
    warna: AppColors.navy,
    tinggiBaris: 1.2,
  );

  /// "Halo, Sarah!", nama wisata di halaman detail
  static TextStyle get judulHalaman =>
      jakarta(22, tebal: FontWeight.w800, warna: AppColors.navy);

  /// "Destinasi Populer", "Kategori Pilihan"
  static TextStyle get judulBagian =>
      jakarta(19, tebal: FontWeight.w700, warna: AppColors.navy);

  /// Nama wisata di kartu: "Raja Ampat"
  static TextStyle get judulKartu =>
      jakarta(18, tebal: FontWeight.w800, warna: AppColors.navy);

  /// Judul kecil / label kotak isian: "Email atau Nomor Telepon"
  static TextStyle get subjudul =>
      jakarta(14, tebal: FontWeight.w700, warna: AppColors.navy);

  /// Teks paragraf biasa
  static TextStyle get isi => jakarta(14, tinggiBaris: 1.5);

  /// Harga: "Rp 350.000"
  static TextStyle get harga =>
      jakarta(16, tebal: FontWeight.w800, warna: AppColors.primer);

  /// Keterangan kecil: "Mulai dari", "Papua Barat"
  static TextStyle get kecil => inter(12);
}
