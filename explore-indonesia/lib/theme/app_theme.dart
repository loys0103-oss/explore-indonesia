import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_ukuran.dart';

/// Tema aplikasi = "seragam" yang dipakai semua halaman.
///
/// Di sini kita atur sekali saja: font, warna tombol, bentuk kotak isian,
/// dan lain-lain. Halaman tidak perlu mengatur ulang gaya yang sama.
class AppTheme {
  static ThemeData get light {
    final dasar = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primer,
        primary: AppColors.primer,
        error: AppColors.bahaya,
        surface: AppColors.putih,
      ),
      scaffoldBackgroundColor: AppColors.latar,
    );

    // Font utama Plus Jakarta Sans untuk semua teks.
    // .apply(...) artinya "pakai set font ini, tapi ganti warnanya".
    // (Sebelumnya di sini ada error karena kata .apply tidak ditulis.)
    final teksJakarta = GoogleFonts.plusJakartaSansTextTheme(dasar.textTheme)
        .apply(bodyColor: AppColors.teks, displayColor: AppColors.navy);

    // Teks kecil (keterangan, label) memakai font Inter, sesuai desain.
    final teksLengkap = teksJakarta.copyWith(
      bodySmall: GoogleFonts.inter(fontSize: 12, color: AppColors.pudar),
      labelSmall: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.pudar,
      ),
    );

    final sudutTombol = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
    );

    OutlineInputBorder garisKotak(Color warna, [double tebal = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        borderSide: BorderSide(color: warna, width: tebal),
      );
    }

    return dasar.copyWith(
      textTheme: teksLengkap,

      // Bilah atas halaman (AppBar).
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.latar,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),

      // Tombol biru utama (misal "Login", "Pesan Tiket").
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primer,
          foregroundColor: AppColors.putih,
          disabledBackgroundColor: AppColors.garis,
          disabledForegroundColor: AppColors.pudar,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: sudutTombol,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // Tombol bergaris (misal "Batal").
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size.fromHeight(54),
          side: const BorderSide(color: AppColors.garis),
          shape: sudutTombol,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Tombol teks (misal "Lupa kata sandi?", "Lihat Semua").
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primer,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // Kotak isian (TextField) seperti di halaman Login & Daftar.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.putih,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: GoogleFonts.inter(fontSize: 15, color: AppColors.pudar),
        border: garisKotak(AppColors.garis),
        enabledBorder: garisKotak(AppColors.garis),
        focusedBorder: garisKotak(AppColors.primer, 1.5),
        errorBorder: garisKotak(AppColors.bahaya),
        focusedErrorBorder: garisKotak(AppColors.bahaya, 1.5),
        errorStyle: GoogleFonts.inter(fontSize: 12, color: AppColors.bahaya),
      ),

      // Kotak centang (misal "Ingat saya").
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: const BorderSide(color: AppColors.pudar, width: 1.2),
      ),

      // Pesan singkat yang muncul di bawah layar (SnackBar).
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          color: AppColors.putih,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.garis,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
