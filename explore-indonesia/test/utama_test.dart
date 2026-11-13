// Tes halaman utama: Login -> Beranda, navigasi bawah, favorit, keluar akun.
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/auth/login_screen.dart';
import 'package:explore_indonesia/screens/profil/profil_screen.dart';
import 'package:explore_indonesia/screens/utama/utama_screen.dart';
import 'package:explore_indonesia/widgets/kartu_wisata.dart';
import 'package:explore_indonesia/widgets/navigasi_bawah.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Tunggu data contoh (jeda pura-pura 300-900 ms) lalu gambar ulang.
Future<void> _tungguData(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// Login akun contoh sebelum membuka Home.
///
/// Di dalam testWidgets, waktu adalah "waktu pura-pura" yang hanya maju
/// saat tester.pump dipanggil. AuthRepository.masuk menunggu 900 ms,
/// jadi harus dijalankan dengan tester.runAsync (waktu sungguhan),
/// kalau tidak, tes akan menunggu selamanya.
Future<void> _masukAkunContoh(
  WidgetTester tester, {
  required bool ingatSaya,
}) async {
  await tester.runAsync(
    () => AuthRepository.instance.masuk(
      identitas: 'sarah.amanda@email.com',
      kataSandi: 'jelajah123',
      ingatSaya: ingatSaya,
    ),
  );
}

void main() {
  testWidgets('Home tanpa login dialihkan ke Login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    await AuthRepository.instance.keluar();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    await AuthRepository.instance.keluar();
  });

  testWidgets('Login berhasil membuka Home berisi Beranda', (tester) async {
    // Layar tinggi: kartu "Destinasi Populer" ada di bawah, dan ListView
    // hanya membuat bagian yang terlihat.
    await tester.binding.setSurfaceSize(const Size(390, 1600));
    await tester.pumpWidget(aplikasiDi(Rute.login));

    final isian = find.byType(TextFormField);
    await tester.enterText(isian.at(0), 'sarah.amanda@email.com');
    await tester.enterText(isian.at(1), 'jelajah123');
    await tester.tap(find.text('Login'));
    await _tungguData(tester);

    expect(find.byType(UtamaScreen), findsOneWidget);
    expect(find.byType(NavigasiBawah), findsOneWidget);
    expect(find.text('Halo, Sarah! 👋'), findsOneWidget);
    expect(find.byType(KartuWisata), findsWidgets);
  });

  testWidgets('Kelima menu navigasi bawah bisa dibuka', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await _masukAkunContoh(tester, ingatSaya: false);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tungguData(tester);

    Finder menu(String label) => find.descendant(
      of: find.byType(NavigasiBawah),
      matching: find.text(label),
    );

    await tester.tap(menu('Jelajah'));
    await _tungguData(tester);
    expect(find.textContaining('Menampilkan'), findsOneWidget);

    await tester.tap(menu('Pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesanan aktif'), findsOneWidget);

    await tester.tap(menu('Favorit'));
    await _tungguData(tester);
    // Akun contoh sudah punya 2 favorit (Raja Ampat & Bromo).
    expect(find.text('Semua (2)'), findsOneWidget);

    await tester.tap(menu('Profil'));
    await tester.pumpAndSettle();
    // Tombol Edit Profil = ikon pensil kecil (design/profil.png).
    expect(find.byTooltip('Edit Profil'), findsOneWidget);

    await tester.tap(menu('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori Wisata'), findsOneWidget);
  });

  testWidgets('Keluar akun dengan konfirmasi kembali ke Login', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await _masukAkunContoh(tester, ingatSaya: true);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tungguData(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigasiBawah),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    // Tombol Keluar Akun ada di bagian bawah Profil: gulir dulu.
    await tester.scrollUntilVisible(
      find.text('Keluar Akun'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(ProfilScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Keluar Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsOneWidget);

    await tester.tap(find.text('Ya, Keluar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(AuthRepository.instance.sudahMasuk, isFalse);
    expect(PenyimpananLokal.ambilSesi(), isNull);
  });
}
