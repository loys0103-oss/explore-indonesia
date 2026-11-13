// Tes perbaikan FINAL AUDIT TAHAP 5 (temuan T1 sampai T6).
import 'dart:async';

import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/notifikasi_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/preferensi_repository.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/detail_wisata.dart';
import 'package:explore_indonesia/models/draf_pemesanan.dart';
import 'package:explore_indonesia/models/pemesanan.dart';
import 'package:explore_indonesia/models/preferensi.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/etiket/e_tiket_screen.dart';
import 'package:explore_indonesia/screens/favorit/widgets/kartu_favorit.dart';
import 'package:explore_indonesia/screens/pesanan/detail_pesanan_screen.dart';
import 'package:explore_indonesia/theme/app_ukuran.dart';
import 'package:explore_indonesia/utils/format.dart';
import 'package:explore_indonesia/utils/validator.dart';
import 'package:explore_indonesia/widgets/gambar_wisata.dart';
import 'package:explore_indonesia/widgets/header_aplikasi.dart';
import 'package:explore_indonesia/widgets/navigasi_bawah.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Biarkan semua jeda pura-pura (Future.delayed) selesai.
Future<void> _tunggu(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _ketuk(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _tunggu(tester);
}

Finder _menuBawah(String label) =>
    find.descendant(of: find.byType(NavigasiBawah), matching: find.text(label));

Finder _judulHeader(String judul) => find.descendant(
  of: find.byType(HeaderAplikasi),
  matching: find.text(judul),
);

void main() {
  final repo = PemesananRepository.instance;
  final pref = PreferensiRepository.instance;

  // Semua locale (Indonesia & English) untuk format tanggal.
  setUpAll(() => initializeDateFormatting());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    repo.bersihkan();
    NotifikasiRepository.instance.bersihkan();
    pref.muatUlang(); // kembali ke bawaan: Indonesia + IDR
  });

  Future<void> masuk(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1800));
    await tester.runAsync(
      () => AuthRepository.instance.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      ),
    );
  }

  /// Pesanan Raja Ampat 2 Dewasa (waktu pura-pura, lihat tahap5_halaman_test).
  Future<Pemesanan> buatPesanan(
    WidgetTester tester, {
    bool lunas = false,
    bool bayarVa = false,
  }) async {
    Pemesanan? hasil;
    Future<void> buat() async {
      final d = (await WisataRepository().ambilDetailLengkap(1))!;
      final dewasa = d.tiket.firstWhere((t) => t.jenis == 'Dewasa');
      final p = await repo.buatPemesanan(
        DrafPemesanan(
          wisata: d.wisata,
          tanggalKunjungan: DateTime.now().add(const Duration(days: 3)),
          jumlahPerTiket: {dewasa.id: 2},
          daftarTiket: d.tiket,
          namaPemesan: 'Sarah Amanda',
          emailPemesan: 'sarah.amanda@email.com',
          teleponPemesan: '081234567890',
          biayaLayanan: 0,
        ),
      );
      if (lunas || bayarVa) await repo.buatPembayaran(p.id, 'bca_va');
      if (lunas) await repo.simulasikanHasil(p.id, berhasil: true);
      hasil = repo.ambilPemesanan(p.id);
    }

    unawaited(buat());
    await _tunggu(tester);
    await _tunggu(tester);
    return hasil!;
  }

  // ------------------------------------------------------------------ T1
  testWidgets('T1: "Kembali ke Beranda" dari E-Tiket (dibuka dari tab '
      'Pesanan) membuka tab Beranda', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    await buatPesanan(tester, lunas: true);

    await tester.tap(_menuBawah('Pesanan'));
    await _tunggu(tester);
    expect(_judulHeader('Pesanan Saya'), findsOneWidget);

    await _ketuk(tester, find.text('Lihat E-Tiket'));
    expect(find.byType(ETiketScreen), findsOneWidget);

    await _ketuk(tester, find.text('Kembali ke Beranda'));
    expect(find.byType(ETiketScreen), findsNothing);
    expect(_judulHeader('Beranda'), findsOneWidget);
    expect(find.text('Kategori Wisata'), findsOneWidget);
  });

  testWidgets('T1: "Bayar Nanti & Simpan ke Pesanan Saya" membuka tab '
      'Pesanan', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    final p = await buatPesanan(tester, bayarVa: true);

    // Buka instruksi bayar dari kartu di tab Pesanan, lalu pindah ke
    // tab Beranda dulu supaya terbukti tombol ini benar-benar memilih tab.
    await tester.tap(_menuBawah('Pesanan'));
    await _tunggu(tester);
    await _ketuk(tester, find.text('Bayar Sekarang'));
    expect(find.text(p.kodeBooking), findsWidgets);
    await _ketuk(tester, find.text('Bayar Nanti & Simpan ke Pesanan Saya'));
    expect(_judulHeader('Pesanan Saya'), findsOneWidget);
    expect(find.text('#${p.kodeBooking}'), findsOneWidget);
  });

  // ------------------------------------------------------------------ T2
  testWidgets('T2: Ketentuan dari halaman Daftar tetap meminta persetujuan', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      aplikasiDenganTumpukan([(Rute.daftar, null), (Rute.ketentuan, null)]),
    );
    await _tunggu(tester);
    expect(find.text('Saya Mengerti'), findsOneWidget);
  });

  // ------------------------------------------------------------------ T3
  testWidgets('T3: mode USD menampilkan catatan Rupiah di Booking; harga '
      'transaksi tetap Rupiah', (tester) async {
    await masuk(tester);
    final d = (await tester.runAsync<DetailWisata?>(
      () => WisataRepository().ambilDetailLengkap(1),
    ))!;
    await tester.runAsync(
      () => pref.simpan(bahasa: Bahasa.indonesia, mataUang: MataUang.usd),
    );
    await tester.pumpWidget(
      aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.booking, d)]),
    );
    await _tunggu(tester);
    expect(
      find.textContaining('Transaksi diproses dalam Rupiah'),
      findsOneWidget,
    );
    // Harga tiket Dewasa tetap Rupiah (ditulis sebagai teks kaya).
    expect(find.textContaining('Rp 350.000', findRichText: true), findsWidgets);
    expect(find.textContaining('US\$'), findsWidgets); // kurs di catatan
  });

  testWidgets('T3: mode IDR tidak menampilkan catatan USD', (tester) async {
    await masuk(tester);
    final d = (await tester.runAsync<DetailWisata?>(
      () => WisataRepository().ambilDetailLengkap(1),
    ))!;
    await tester.pumpWidget(
      aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.booking, d)]),
    );
    await _tunggu(tester);
    expect(
      find.textContaining('Transaksi diproses dalam Rupiah'),
      findsNothing,
    );
  });

  // ------------------------------------------------------------------ T4
  testWidgets('T4: English menerjemahkan navigasi, judul, status, kartu, '
      'notifikasi, dan tanggal', (tester) async {
    await masuk(tester);
    await tester.runAsync(
      () => pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.idr),
    );
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);

    for (final l in ['Home', 'Explore', 'Bookings', 'Favorites', 'Profile']) {
      expect(_menuBawah(l), findsOneWidget, reason: l);
    }
    expect(_judulHeader('Home'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);

    await tester.tap(_menuBawah('Bookings'));
    await _tunggu(tester);
    expect(find.text('No active bookings yet'), findsOneWidget);

    final p = await buatPesanan(tester);
    await _tunggu(tester);
    expect(find.text('Active (1)'), findsOneWidget);
    expect(find.text('No Payment Method Yet'), findsOneWidget);
    expect(find.text('2 tickets (2 Adult)'), findsOneWidget);
    expect(find.text('Pay Now'), findsOneWidget);

    // Notifikasi tersimpan dua bahasa -> tampil versi English.
    await _ketuk(tester, find.byTooltip('Notifications'));
    expect(find.text('Booking ${p.kodeBooking} created'), findsOneWidget);
    expect(find.text('Welcome to Explore Indonesia'), findsOneWidget);

    // Tanggal & validasi ikut bahasa.
    expect(
      Format.tanggal(DateTime(2026, 11, 12)),
      'Thursday, 12 November 2026',
    );
    expect(Validator.telepon(''), 'Phone number is required');
  });

  testWidgets('T4: ganti bahasa saat tab sudah terbuka -> semua teks ikut '
      'berubah (termasuk widget const)', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    await buatPesanan(tester);
    await tester.tap(_menuBawah('Pesanan'));
    await _tunggu(tester);
    expect(find.text('Butuh Bantuan Tiket?'), findsOneWidget);

    unawaited(pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.idr));
    await _tunggu(tester);
    expect(find.text('Need Help With a Ticket?'), findsOneWidget);
    expect(find.text('Butuh Bantuan Tiket?'), findsNothing);
    expect(_judulHeader('My Bookings'), findsOneWidget);
  });

  test(
    'T4: pilihan bahasa tetap tersimpan setelah refresh; bawaan Indonesia',
    () async {
      expect(pref.bahasa, Bahasa.indonesia); // bawaan
      expect(Format.tanggal(DateTime(2026, 11, 12)), 'Kamis, 12 November 2026');
      await pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.idr);
      pref.muatUlang(); // "refresh"
      expect(pref.bahasa, Bahasa.inggris);
      expect(Validator.telepon(''), 'Phone number is required');
    },
  );

  // ------------------------------------------------------------------ T5
  testWidgets('T5: nama filter Favorit sama dengan label kartu & filter '
      'berfungsi', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    await tester.tap(_menuBawah('Favorit'));
    await _tunggu(tester);

    // Raja Ampat berlabel "Pantai", Bromo berlabel "Gunung".
    expect(find.byType(KartuFavorit), findsNWidgets(2));
    for (final nama in ['Pantai', 'Gunung']) {
      // muncul 2 kali: sebagai tombol saring DAN sebagai label kartu
      expect(find.text(nama), findsNWidgets(2), reason: nama);
    }
    await tester.tap(find.text('Gunung').first);
    await _tunggu(tester);
    expect(find.byType(KartuFavorit), findsOneWidget);
    expect(find.textContaining('Bromo'), findsWidgets);
    expect(find.textContaining('Raja Ampat'), findsNothing);
  });

  // ------------------------------------------------------------------ T6
  testWidgets('T6: foto Detail Pesanan hanya bulat di sudut atas; Edit '
      'Profil berupa ikon pensil', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    await buatPesanan(tester);

    // Buka Detail Pesanan seperti pengguna: tab Pesanan -> Lihat Detail.
    await tester.tap(_menuBawah('Pesanan'));
    await _tunggu(tester);
    await _ketuk(tester, find.text('Lihat Detail'));
    expect(find.byType(DetailPesananScreen), findsOneWidget);
    final klip = tester.widget<ClipRRect>(
      find
          .ancestor(
            of: find.byType(GambarWisata).first,
            matching: find.byType(ClipRRect),
          )
          .first,
    );
    expect(
      klip.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(AppUkuran.sudutBesar)),
    );

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _tunggu(tester);
    await tester.tap(_menuBawah('Profil'));
    await _tunggu(tester);
    expect(find.byTooltip('Edit Profil'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Edit Profil'),
      findsNothing, // tombol garis lebar yang lama sudah tidak ada
    );
  });
}
