// Tes halaman Favorit (kisi 2 kolom): buka detail, pesan, hapus, empty state.
// Dipisah ke file sendiri karena tes ini MENGHAPUS favorit akun contoh.
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/favorit_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/booking/booking_screen.dart';
import 'package:explore_indonesia/screens/detail/detail_wisata_screen.dart';
import 'package:explore_indonesia/screens/favorit/widgets/kartu_favorit.dart';
import 'package:explore_indonesia/widgets/navigasi_bawah.dart';
import 'package:explore_indonesia/widgets/tombol_favorit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Tutup halaman paling atas (Detail Wisata memakai tombol kembali
/// buatan sendiri, jadi tester.pageBack() tidak bisa dipakai).
Future<void> _tutup(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await _tunggu(tester);
}

Future<void> _tunggu(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('Favorit: detail, pesan, hapus sampai kosong', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    await tester.runAsync(
      () => AuthRepository.instance.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      ),
    );
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigasiBawah),
        matching: find.text('Favorit'),
      ),
    );
    await _tunggu(tester);

    // Akun contoh punya 2 favorit: tampil sebagai 2 kartu (kisi 2 kolom).
    expect(find.byType(KartuFavorit), findsNWidgets(2));
    expect(find.text('Semua (2)'), findsOneWidget);
    final kiri = tester.getTopLeft(find.byType(KartuFavorit).at(0));
    final kanan = tester.getTopLeft(find.byType(KartuFavorit).at(1));
    expect(kiri.dy, kanan.dy); // sejajar = dua kolom
    expect(kanan.dx, greaterThan(kiri.dx));

    // Kartu -> Detail Wisata.
    await tester.tap(find.text('Raja Ampat'));
    await _tunggu(tester);
    expect(find.byType(DetailWisataScreen), findsOneWidget);
    await _tutup(tester);

    // "Pesan" -> langsung ke halaman Booking.
    await tester.tap(find.text('Pesan').first);
    await _tunggu(tester);
    expect(find.byType(BookingScreen), findsOneWidget);
    await _tutup(tester);

    // Hapus satu favorit -> tinggal 1, status di repository ikut berubah.
    await tester.tap(
      find.descendant(
        of: find.byType(KartuFavorit).first,
        matching: find.byType(TombolFavorit),
      ),
    );
    await _tunggu(tester);
    expect(find.byType(KartuFavorit), findsOneWidget);
    expect(FavoritRepository.instance.jumlah, 1);

    // Hapus yang terakhir -> Empty State.
    await tester.tap(find.byType(TombolFavorit).first);
    await _tunggu(tester);
    expect(find.text('Belum ada favorit'), findsOneWidget);
    expect(find.text('Jelajahi Destinasi'), findsOneWidget);
  });
}
