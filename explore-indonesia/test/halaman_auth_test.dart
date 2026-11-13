// Tes tampilan halaman Login & Daftar: validasi dan perpindahan halaman.
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/auth/login_screen.dart';
import 'package:explore_indonesia/screens/auth/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Membuka aplikasi langsung di halaman tertentu (lihat bantu_tes.dart).
Widget _aplikasi(String rute) => aplikasiDi(rute);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
  });

  testWidgets('Login kosong menampilkan pesan error', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_aplikasi(Rute.login));

    await tester.tap(find.text('Login'));
    await tester.pump();

    expect(find.text('Email atau nomor telepon wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('Login -> Daftar -> kembali ke Login', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_aplikasi(Rute.login));

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Daftar: konfirmasi beda & S&K belum dicentang', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    await tester.pumpWidget(_aplikasi(Rute.daftar));

    final isian = find.byType(TextFormField);
    await tester.enterText(isian.at(0), 'Budi Santoso');
    await tester.enterText(isian.at(1), 'budi@email.com');
    await tester.enterText(isian.at(2), '081111111111');
    await tester.enterText(isian.at(3), 'rahasia123');
    await tester.enterText(isian.at(4), 'rahasia999');

    await tester.tap(find.text('Buat Akun').last);
    await tester.pump();

    expect(find.text('Konfirmasi kata sandi tidak sama'), findsOneWidget);
    expect(
      find.textContaining('Kamu harus menyetujui Ketentuan'),
      findsOneWidget,
    );
  });

  testWidgets('Daftar -> Ketentuan -> "Saya Mengerti" mencentang S&K', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    await tester.pumpWidget(_aplikasi(Rute.daftar));

    await tester.tap(find.text('Ketentuan & Privasi'));
    await tester.pumpAndSettle();
    expect(find.text('Ketentuan Penggunaan'), findsWidgets);

    // Centang persetujuan lalu tekan "Saya Mengerti".
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Saya Mengerti'));
    await tester.pumpAndSettle();

    // Kembali di Daftar, kotak persetujuan sudah tercentang.
    final kotak = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(kotak.value, isTrue);
  });
}
