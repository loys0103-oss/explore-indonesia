// Tes tampilan alur pemesanan:
// Detail -> Booking -> Konfirmasi -> Metode -> Menunggu -> Berhasil -> E-Tiket
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/models/status.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/booking/booking_screen.dart';
import 'package:explore_indonesia/screens/booking/konfirmasi_screen.dart';
import 'package:explore_indonesia/screens/etiket/e_tiket_screen.dart';
import 'package:explore_indonesia/screens/pembayaran/metode_pembayaran_screen.dart';
import 'package:explore_indonesia/screens/pembayaran/status_pembayaran_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Biarkan semua jeda pura-pura (Future.delayed) selesai.
Future<void> _tunggu(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _ketuk(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _tunggu(tester);
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    PemesananRepository.instance.bersihkan();
  });

  Future<void> bukaDetailRajaAmpat(WidgetTester tester) async {
    // Layar uji tinggi: ListView hanya membuat bagian yang terlihat.
    await tester.binding.setSurfaceSize(const Size(390, 2400));
    await tester.runAsync(
      () => AuthRepository.instance.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      ),
    );
    await tester.pumpWidget(
      aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.detail, 1)]),
    );
    await _tunggu(tester);
  }

  Future<void> isiBooking(WidgetTester tester) async {
    await tester.tap(find.text('Pesan Tiket'));
    await _tunggu(tester);
    expect(find.byType(BookingScreen), findsOneWidget);

    // Validasi: tanpa tanggal & tiket -> tetap di Booking.
    await tester.tap(find.text('Lanjutkan'));
    await tester.pump();
    expect(find.text('Pilih tanggal kunjungan terlebih dahulu'), findsWidgets);
    expect(find.text('Pilih minimal 1 tiket'), findsOneWidget);
    expect(find.byType(KonfirmasiScreen), findsNothing);

    // Pilih tanggal besok (chip kedua) dan 2 Dewasa + 1 Anak.
    final besok = DateTime.now().add(const Duration(days: 1));
    await _ketuk(tester, find.text('${besok.day}').first);
    await _ketuk(tester, find.byTooltip('Tambah Dewasa'));
    await _ketuk(tester, find.byTooltip('Tambah Dewasa'));
    await _ketuk(tester, find.byTooltip('Tambah Anak-anak'));
    // Total otomatis: 2 x 350.000 + 175.000 = 875.000
    expect(find.text('Rp 875.000'), findsWidgets);

    await tester.tap(find.text('Lanjutkan'));
    await _tunggu(tester);
    expect(find.byType(KonfirmasiScreen), findsOneWidget);
    expect(find.text('Sarah Amanda'), findsOneWidget);
    expect(find.text('3 tiket'), findsOneWidget);
  }

  testWidgets('Alur lengkap VA: menunggu -> berhasil -> e-tiket', (
    tester,
  ) async {
    await bukaDetailRajaAmpat(tester);
    expect(find.text('Raja Ampat'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Kuliner Sekitar'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Papeda & Ikan Kuah Kuning'), findsOneWidget);
    await isiBooking(tester);

    await tester.tap(find.text('Lanjutkan Pembayaran'));
    await _tunggu(tester);
    expect(find.byType(MetodePembayaranScreen), findsOneWidget);
    expect(find.textContaining('MODE SIMULASI'), findsOneWidget);

    // Tanpa memilih metode -> ditolak.
    await tester.tap(find.text('Konfirmasi Pembayaran'));
    await tester.pump();
    expect(find.byType(StatusPembayaranScreen), findsNothing);

    await _ketuk(tester, find.text('BCA Virtual Account'));
    await tester.tap(find.text('Konfirmasi Pembayaran'));
    await _tunggu(tester);
    expect(find.byType(StatusPembayaranScreen), findsOneWidget);
    expect(find.text('Menunggu Pembayaran'), findsWidgets);
    expect(find.text('Lunas'), findsNothing, reason: 'belum boleh lunas');

    // Cek Status -> pilih hasil simulasi berhasil.
    await _ketuk(tester, find.text('Cek Status Pembayaran'));
    await _ketuk(tester, find.text('Simulasikan: Pembayaran berhasil'));
    expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);

    await _ketuk(tester, find.text('Lihat E-Tiket'));
    expect(find.byType(ETiketScreen), findsOneWidget);
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.textContaining('EXP-'), findsWidgets);
  });

  testWidgets('Gagal lalu Coba Bayar Lagi kembali ke metode', (tester) async {
    await bukaDetailRajaAmpat(tester);
    await isiBooking(tester);
    await tester.tap(find.text('Lanjutkan Pembayaran'));
    await _tunggu(tester);
    // "GoPay" muncul 2x (kotak logo & nama), jadi ketuk keterangannya.
    await _ketuk(tester, find.text('Konfirmasi di aplikasi Gojek'));
    await tester.tap(find.text('Konfirmasi Pembayaran'));
    await _tunggu(tester);

    await _ketuk(tester, find.text('Cek Status Pembayaran'));
    await _ketuk(tester, find.text('Simulasikan: Pembayaran gagal'));
    expect(find.text('Pembayaran Gagal'), findsOneWidget);
    expect(find.text('Lunas'), findsNothing);

    await _ketuk(tester, find.text('Coba Bayar Lagi'));
    expect(find.byType(MetodePembayaranScreen), findsOneWidget);
  });

  testWidgets(
    'Bayar di lokasi: menunggu, tidak lunas, lalu konfirmasi petugas',
    (tester) async {
      await bukaDetailRajaAmpat(tester);
      await isiBooking(tester);
      await tester.tap(find.text('Lanjutkan Pembayaran'));
      await _tunggu(tester);
      await _ketuk(tester, find.text('Bayar Langsung di Lokasi Wisata'));
      await tester.tap(find.text('Konfirmasi Pembayaran'));
      await _tunggu(tester);

      expect(find.text('Kode Booking (tunjukkan di loket)'), findsOneWidget);
      expect(find.text('Lunas'), findsNothing);
      final p = PemesananRepository.instance.pesananSaya().first;
      expect(p.status, StatusPemesanan.menungguPembayaran);

      await _ketuk(tester, find.text('Simulasi: Konfirmasi Petugas Loket'));
      expect(find.text('Pembayaran Berhasil!'), findsOneWidget);
      expect(
        PemesananRepository.instance.ambilPemesanan(p.id)!.status,
        StatusPemesanan.aktif,
      );
    },
  );
}
