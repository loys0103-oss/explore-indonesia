// Tes tampilan Beranda & Jelajah: kategori, subkategori Alam, pencarian,
// tombol Detail, dan favorit yang konsisten antarhalaman.
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/detail/detail_wisata_screen.dart';
import 'package:explore_indonesia/screens/jelajah/jelajah_screen.dart';
import 'package:explore_indonesia/widgets/chip_pilihan.dart';
import 'package:explore_indonesia/widgets/kartu_wisata_lebar.dart';
import 'package:explore_indonesia/widgets/navigasi_bawah.dart';
import 'package:explore_indonesia/widgets/tombol_favorit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

Future<void> _tungguData(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// Buka Home sebagai akun contoh, lalu pindah ke tab Jelajah.
Future<void> _bukaJelajah(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(390, 2400));
  await tester.runAsync(
    () => AuthRepository.instance.masuk(
      identitas: 'sarah.amanda@email.com',
      kataSandi: 'jelajah123',
      ingatSaya: false,
    ),
  );
  await tester.pumpWidget(aplikasiDi(Rute.beranda));
  await _tungguData(tester);
  await tester.tap(
    find.descendant(
      of: find.byType(NavigasiBawah),
      matching: find.text('Jelajah'),
    ),
  );
  await _tungguData(tester);
}

Finder _chip(String label) =>
    find.widgetWithText(ChipPilihan, label).hitTestable();

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    await AuthRepository.instance.keluar();
  });

  testWidgets('Alam menampilkan subkategori, Air Terjun menyaring hasil', (
    tester,
  ) async {
    await _bukaJelajah(tester);
    expect(find.text('Jelajahi Indonesia'), findsOneWidget);
    expect(find.text('Menampilkan 10 destinasi'), findsOneWidget);

    await tester.tap(_chip('Alam'));
    await _tungguData(tester);
    for (final sub in ['Gunung', 'Air Terjun', 'Danau', 'Hutan', 'Bukit']) {
      // Baris subkategori bisa digeser, jadi chip boleh di luar layar.
      expect(
        find.widgetWithText(ChipPilihan, sub),
        findsOneWidget,
        reason: 'chip $sub tidak ada',
      );
    }

    await tester.tap(_chip('Air Terjun'));
    await _tungguData(tester);
    expect(find.text('Menampilkan 1 destinasi'), findsOneWidget);
    expect(find.text('Air Terjun Tumpak Sewu'), findsOneWidget);
  });

  testWidgets('Pencarian tanpa hasil menampilkan pesan, × menghapus', (
    tester,
  ) async {
    await _bukaJelajah(tester);
    final jelajah = find.byType(JelajahScreen);
    await tester.enterText(
      find.descendant(of: jelajah, matching: find.byType(TextField)),
      'zzzz',
    );
    await _tungguData(tester);
    expect(find.text('Destinasi tidak ditemukan'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await _tungguData(tester);
    expect(find.text('Menampilkan 10 destinasi'), findsOneWidget);
  });

  testWidgets('Tombol Detail membuka halaman detail', (tester) async {
    await _bukaJelajah(tester);
    await tester.tap(
      find
          .descendant(
            of: find.byType(KartuWisataLebar).first,
            matching: find.text('Detail'),
          )
          .first,
    );
    await _tungguData(tester);
    expect(find.byType(DetailWisataScreen), findsOneWidget);
    expect(find.text('Tentang Destinasi'), findsOneWidget);
  });

  testWidgets('Favorit di Jelajah ikut berubah di tab Favorit', (tester) async {
    await _bukaJelajah(tester);
    // Kartu pertama (urutan populer) = Pantai Kelingking, belum favorit.
    final kartu = find.byType(KartuWisataLebar).first;
    final hati = find.descendant(
      of: kartu,
      matching: find.byType(TombolFavorit),
    );
    expect(tester.widget<TombolFavorit>(hati).aktif, isFalse);

    await tester.tap(hati);
    await tester.pumpAndSettle();
    expect(tester.widget<TombolFavorit>(hati).aktif, isTrue);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigasiBawah),
        matching: find.text('Favorit'),
      ),
    );
    await _tungguData(tester);
    // Akun contoh sudah punya 2 favorit, sekarang jadi 3.
    expect(find.text('Semua (3)'), findsOneWidget);
  });
}
