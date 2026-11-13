// Tes alur Onboarding: Lanjut, Lewati, Mulai Jelajahi, dan tidak muncul lagi.
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/main.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/auth/login_screen.dart';
import 'package:explore_indonesia/screens/onboarding/onboarding_screen.dart';
import 'package:explore_indonesia/screens/splash/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({}); // pengguna baru
    await PenyimpananLokal.siapkan();
    await AuthRepository.instance.keluar();
  });

  testWidgets('Lanjut x2 sampai slide 3, lalu Mulai Jelajahi ke Login', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(aplikasiDi(Rute.onboarding));

    expect(find.text('Temukan Destinasi Impianmu'), findsOneWidget);
    expect(find.text('NUSANTARA GO'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Jelajahi Keindahan Indonesia'), findsOneWidget);
    expect(find.text('Galeri Foto'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Pesan Tiket dengan Mudah'), findsOneWidget);
    expect(find.text('Bayar Online'), findsOneWidget);
    expect(find.text('Bayar di Lokasi'), findsOneWidget);

    await tester.tap(find.text('Mulai Jelajahi'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(PenyimpananLokal.onboardingSelesai, isTrue);

    // Onboarding dibuang dari tumpukan: tidak bisa "kembali" ke sana.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);
  });

  testWidgets('Lewati langsung ke Login', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(aplikasiDi(Rute.onboarding));

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(PenyimpananLokal.onboardingSelesai, isTrue);
  });

  testWidgets('Setelah selesai, Splash langsung ke Login (bukan Onboarding)', (
    tester,
  ) async {
    await PenyimpananLokal.tandaiOnboardingSelesai();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(const ExploreIndonesiaApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('Layar kecil (320x568) tidak overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    await tester.pumpWidget(aplikasiDi(Rute.onboarding));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Mulai Jelajahi'), findsOneWidget);
  });
}
