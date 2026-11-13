// Tes tampilan Tahap 5: Pesanan Saya (Aktif/Riwayat), Detail Pesanan &
// pembatalan, Profil + semua menu, Edit Profil, Bahasa & Mata Uang,
// Notifikasi, dan Pusat Bantuan.
import 'dart:async';

import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/notifikasi_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/preferensi_repository.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/draf_pemesanan.dart';
import 'package:explore_indonesia/models/pemesanan.dart';
import 'package:explore_indonesia/models/preferensi.dart';
import 'package:explore_indonesia/models/status.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/legal/terms_screen.dart';
import 'package:explore_indonesia/screens/pesanan/detail_pesanan_screen.dart';
import 'package:explore_indonesia/screens/profil/edit_profil_screen.dart';
import 'package:explore_indonesia/screens/profil/profil_screen.dart';
import 'package:explore_indonesia/widgets/navigasi_bawah.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Biarkan semua jeda pura-pura (Future.delayed) selesai.
Future<void> _tunggu(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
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

void main() {
  final repo = PemesananRepository.instance;

  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    repo.bersihkan();
    NotifikasiRepository.instance.bersihkan();
    PreferensiRepository.instance.muatUlang();
  });

  Future<void> masuk(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1600));
    await tester.runAsync(
      () => AuthRepository.instance.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      ),
    );
  }

  /// Pesanan Raja Ampat 2 Dewasa, 3 hari lagi (belum dibayar).
  ///
  /// Memakai waktu pura-pura (pump), BUKAN runAsync: dengan waktu sungguhan,
  /// paket google_fonts sempat mencoba mengunduh font dari internet (yang
  /// tidak tersedia saat tes) dan menimbulkan error.
  Future<Pemesanan> buatPesanan(WidgetTester tester) async {
    Pemesanan? hasil;
    Future<void> buat() async {
      final d = (await WisataRepository().ambilDetailLengkap(1))!;
      final dewasa = d.tiket.firstWhere((t) => t.jenis == 'Dewasa');
      hasil = await repo.buatPemesanan(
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
    }

    unawaited(buat());
    await _tunggu(tester);
    return hasil!;
  }

  testWidgets('Pesanan Saya: tab Aktif/Riwayat, detail, lalu pembatalan', (
    tester,
  ) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);

    // Empty state saat belum ada pesanan.
    await tester.tap(_menuBawah('Pesanan'));
    await _tunggu(tester);
    expect(find.text('Belum ada pesanan aktif'), findsOneWidget);

    // Pesanan baru otomatis masuk ke tab Aktif.
    final p = await buatPesanan(tester);
    await _tunggu(tester);
    expect(find.text('Aktif (1)'), findsOneWidget);
    expect(find.text('#${p.kodeBooking}'), findsOneWidget);
    expect(find.text('Belum Pilih Metode Bayar'), findsOneWidget);
    expect(find.text('Rp 700.000'), findsOneWidget);

    // Tab Riwayat masih kosong.
    await tester.tap(find.text('Riwayat (0)'));
    await _tunggu(tester);
    expect(find.text('Riwayat masih kosong'), findsOneWidget);
    await tester.tap(find.text('Aktif (1)'));
    await _tunggu(tester);

    // Buka detail berdasarkan ID pesanan.
    await _ketuk(tester, find.text('Lihat Detail'));
    expect(find.byType(DetailPesananScreen), findsOneWidget);
    expect(find.text(p.kodeBooking), findsOneWidget);
    expect(find.text('Belum dibayar'), findsOneWidget);
    expect(find.text('2x Dewasa @ Rp 350.000'), findsOneWidget);

    // Batalkan: pilih alasan -> konfirmasi -> status Dibatalkan.
    await _ketuk(tester, find.text('Batalkan Pesanan'));
    await _ketuk(tester, find.text('Lanjut'));
    expect(
      find.text('Pilih alasan pembatalan terlebih dahulu'),
      findsOneWidget,
    );
    await _ketuk(tester, find.text('Rencana perjalanan berubah'));
    await _ketuk(tester, find.text('Lanjut'));
    expect(find.text('Batalkan ${p.kodeBooking}?'), findsOneWidget);
    await _ketuk(tester, find.text('Ya, Batalkan'));

    expect(repo.ambilPemesanan(p.id)!.status, StatusPemesanan.dibatalkan);
    expect(find.text('Rencana perjalanan berubah'), findsOneWidget);
    expect(find.text('Dibatalkan pada'), findsOneWidget);
    expect(find.text('Batalkan Pesanan'), findsNothing); // tidak bisa lagi

    // Kembali: pesanan pindah ke Riwayat.
    await tester.pageBack();
    await _tunggu(tester);
    expect(find.text('Aktif (0)'), findsOneWidget);
    await tester.tap(find.text('Riwayat (1)'));
    await _tunggu(tester);
    expect(find.text('#${p.kodeBooking}'), findsOneWidget);
    expect(find.text('Pesan Lagi'), findsOneWidget);
  });

  testWidgets('Profil: setiap menu bisa dibuka lalu kembali', (tester) async {
    await masuk(tester);
    await tester.binding.setSurfaceSize(const Size(390, 2000));
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    await tester.tap(_menuBawah('Profil'));
    await _tunggu(tester);
    expect(find.byType(ProfilScreen), findsOneWidget);

    final menu = <String, Finder>{
      'Edit Profil': find.byType(EditProfilScreen),
      'Pengaturan Akun': find.text('Informasi Akun'),
      'Notifikasi': find.text('Pemberitahuan'),
      'Bahasa & Mata Uang': find.text('Bahasa Aplikasi'),
      'Pusat Bantuan': find.text('Halo, ada yang bisa kami bantu?'),
      'Wisata Ramah Lingkungan': find.text('Tips Wisata'),
      'Ketentuan & Kebijakan Privasi': find.byType(TermsScreen),
    };
    for (final MapEntry(key: label, value: tujuan) in menu.entries) {
      // Edit Profil berupa ikon pensil (tooltip), menu lain berupa tulisan.
      await _ketuk(
        tester,
        label == 'Edit Profil' ? find.byTooltip(label) : find.text(label).first,
      );
      expect(tujuan, findsOneWidget, reason: 'menu "$label"');
      if (label.startsWith('Ketentuan')) {
        // T2: dari Profil hanya untuk dibaca, tanpa minta persetujuan.
        expect(find.text('Saya Mengerti'), findsNothing);
      }
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _tunggu(tester);
      expect(find.byType(ProfilScreen), findsOneWidget);
    }
  });

  testWidgets('Edit Profil: validasi, simpan, dan nama baru tampil', (
    tester,
  ) async {
    await masuk(tester);
    await tester.pumpWidget(
      aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.editProfil, null)]),
    );
    await _tunggu(tester);

    // Tombol pilih foto terlihat & bisa ditekan.
    expect(find.text('Pilih Foto').hitTestable(), findsOneWidget);

    final isian = find.byType(TextFormField);
    // Email terkunci (tidak bisa diubah tanpa verifikasi).
    expect(tester.widget<TextFormField>(isian.at(1)).enabled, isFalse);

    // Validasi: telepon kosong ditolak.
    await tester.enterText(isian.at(2), '');
    await _ketuk(tester, find.text('Simpan Perubahan'));
    expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);

    await tester.enterText(isian.at(0), 'Sarah Amanda Putri');
    await tester.enterText(isian.at(2), '081277776666');
    await _ketuk(tester, find.text('Simpan Perubahan'));

    expect(find.byType(EditProfilScreen), findsNothing); // kembali
    expect(AuthRepository.instance.penggunaAktif!.nama, 'Sarah Amanda Putri');
    await tester.tap(_menuBawah('Profil'));
    await _tunggu(tester);
    expect(find.text('Sarah Amanda Putri'), findsOneWidget);
    expect(find.text('081277776666'), findsOneWidget);

    // Kembalikan nama semula untuk tes lain.
    unawaited(
      AuthRepository.instance.perbaruiProfil(
        nama: 'Sarah Amanda',
        telepon: '081234567890',
      ),
    );
    await _tunggu(tester);
  });

  testWidgets('Bahasa & Mata Uang: pilihan disimpan & tampilan berubah', (
    tester,
  ) async {
    await masuk(tester);
    await tester.pumpWidget(
      aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.bahasa, null)]),
    );
    await _tunggu(tester);

    await _ketuk(tester, find.text('English'));
    await _ketuk(tester, find.text('USD — Dolar Amerika Serikat'));
    await _ketuk(tester, find.text('Simpan Perubahan'));

    final pref = PreferensiRepository.instance;
    expect(pref.bahasa, Bahasa.inggris);
    expect(pref.mataUang, MataUang.usd);
    expect(PenyimpananLokal.bacaTeks('pref_mata_uang'), 'USD');
    // Navigasi bawah berbahasa Inggris & harga wisata dalam perkiraan USD.
    expect(_menuBawah('Home'), findsOneWidget);
    expect(_menuBawah('Bookings'), findsOneWidget);
    expect(find.textContaining('US\$'), findsWidgets);

    unawaited(pref.simpan(bahasa: Bahasa.indonesia, mataUang: MataUang.idr));
    await _tunggu(tester);
  });

  testWidgets('Notifikasi: dari lonceng, tandai semua dibaca', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);
    final p = await buatPesanan(tester);
    await _tunggu(tester);

    await _ketuk(tester, find.byTooltip('Notifikasi'));
    expect(find.text('Pesanan ${p.kodeBooking} dibuat'), findsOneWidget);
    expect(find.text('Selamat datang di Explore Indonesia'), findsOneWidget);
    expect(find.text('Belum dibaca'), findsNWidgets(2));

    await _ketuk(tester, find.text('Tandai Semua Dibaca'));
    expect(find.text('Belum dibaca'), findsNothing);
    expect(NotifikasiRepository.instance.jumlahBelumDibaca, 0);

    // Notifikasi pesanan membuka Detail Pesanan.
    await _ketuk(tester, find.text('Pesanan ${p.kodeBooking} dibuat'));
    expect(find.byType(DetailPesananScreen), findsOneWidget);
  });

  testWidgets('Pusat Bantuan: pencarian pertanyaan', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.bantuan));
    await _tunggu(tester);
    expect(find.text('Bagaimana cara memesan tiket wisata?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'refund');
    await _tunggu(tester);
    expect(
      find.text('Apakah dana saya otomatis kembali setelah membatalkan?'),
      findsOneWidget,
    );
    expect(find.text('Bagaimana cara memesan tiket wisata?'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await _tunggu(tester);
    expect(find.text('Tampilkan semua pertanyaan'), findsOneWidget);
  });
}
