// Tes integrasi: memastikan Tahap 1 (tema, widget, data) dan Tahap 2
// (Splash, Onboarding, rute) berjalan bersama dalam SATU aplikasi.
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/main.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/galeri_komponen_screen.dart';
import 'package:explore_indonesia/screens/onboarding/onboarding_screen.dart';
import 'package:explore_indonesia/screens/splash/splash_screen.dart';
import 'package:explore_indonesia/theme/app_colors.dart';
import 'package:explore_indonesia/widgets/gambar_wisata.dart';
import 'package:explore_indonesia/widgets/tombol_utama.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({}); // pengguna baru
    await PenyimpananLokal.siapkan();
  });

  testWidgets('Aplikasi utama memakai tema Tahap 1 dan mulai dari Splash', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(const ExploreIndonesiaApp());

    // Tema dari lib/theme/app_theme.dart (Tahap 1).
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.colorScheme.primary, AppColors.primer);
    expect(app.theme?.scaffoldBackgroundColor, AppColors.latar);

    // Splash (Tahap 2) memakai widget Tahap 1.
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(GambarWisata), findsOneWidget);
    expect(find.byType(TombolUtama), findsOneWidget);

    // Setelah 3 detik, pindah otomatis ke Onboarding.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('Alamat browser apa pun tetap dimulai dari Splash', (
    tester,
  ) async {
    // Meniru Chrome yang masih menyimpan alamat /#/galeri.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: Rute.galeri,
        routes: Rute.semua,
        onGenerateInitialRoutes: Rute.ruteAwal,
      ),
    );
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(GaleriKomponenScreen), findsNothing);
    // Biarkan Splash selesai (pindah ke Onboarding) agar tidak ada
    // pengatur waktu yang tertinggal.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('Galeri Komponen Tahap 1 tetap ada sebagai dokumentasi', (
    tester,
  ) async {
    // Layar uji dibuat tinggi, karena ListView hanya membuat bagian yang
    // terlihat; kartu wisata ada di bagian bawah halaman Galeri.
    await tester.binding.setSurfaceSize(const Size(390, 2400));
    await tester.pumpWidget(aplikasiDi(Rute.galeri));
    // Galeri memuat data contoh dari WisataRepository (jeda 400 ms).
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(); // gambar ulang setelah data datang
    expect(find.byType(GaleriKomponenScreen), findsOneWidget);
    expect(find.text('Raja Ampat'), findsWidgets);
  });
}
