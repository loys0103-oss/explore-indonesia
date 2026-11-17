// Tes Langkah 7 Bagian A: membuat pesanan lewat API Laravel.
// Memakai "server palsu" (MockClient), jadi TIDAK butuh server menyala.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/pesanan_server_repository.dart';
import 'package:explore_indonesia/data/sumber_metode_pembayaran.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/draf_pemesanan.dart';
import 'package:explore_indonesia/models/metode_pembayaran.dart';
import 'package:explore_indonesia/models/pesanan_server.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/pesanan/pesanan_dibuat_screen.dart';
import 'package:explore_indonesia/utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Server palsu yang meniru AkunController + PesananSayaController.
class ServerPalsu {
  static const harga = 350000; // harga destinasi
  final permintaan = <http.Request>[];
  final pesanan = <Map<String, dynamic>>[];
  bool tolakToken = false;
  int kuotaPromo = 5;

  /// Kode error untuk POST /akun/pemesanan (null = berhasil).
  int? kodeGagalBuat;

  /// POST /akun/pemesanan menjawab 200 tetapi isinya bukan pesanan.
  bool jawabanAneh = false;

  http.Response _json(Object isi, [int kode = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(isi)),
    kode,
    headers: {'content-type': 'application/json'},
  );

  Map<String, dynamic> _rincian(Map isi, {required bool pakaiPromo}) {
    final jumlah = isi['jumlah'] as int;
    final biaya = isi['metode_id'] == 1 ? 4000 : 0;
    final subtotal = harga * jumlah;
    final persen = pakaiPromo ? 30 : 0;
    final diskon = subtotal * persen ~/ 100;
    return {
      'hargaSatuan': harga,
      'jumlah': jumlah,
      'subtotal': subtotal,
      'kodePromo': pakaiPromo ? 'NUSANTARA30' : null,
      'persenDiskon': persen,
      'diskon': diskon,
      'metode': isi['metode_id'] == 1 ? 'BCA Virtual Account' : 'QRIS',
      'biayaAdmin': biaya,
      'total': subtotal - diskon + biaya,
    };
  }

  String? _alasanPromo(Map isi) {
    final kode = (isi['kode_promo'] as String?)?.trim().toUpperCase();
    if (kode == null) return null;
    if (kode != 'NUSANTARA30') return 'Kode promo tidak ditemukan.';
    if (kuotaPromo <= 0) return 'Kuota kode promo NUSANTARA30 sudah habis.';
    return null;
  }

  late final klien = MockClient((r) async {
    permintaan.add(r);
    final jalur = r.url.path.replaceFirst('/api', '');
    final isi = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
    if (r.method == 'POST' && jalur == '/akun/masuk') {
      return _json({'token': 'token-sarah', 'pengguna': {'id': 1, 'nama': 'Sarah Amanda', 'email': 'sarah.amanda@email.com', 'hp': '081234567890'}});
    }
    if (r.method == 'GET' && jalur == '/pembayaran') {
      return _json([
        {'id': 1, 'nama': 'BCA Virtual Account', 'jenis': 'Virtual Account', 'biaya': 4000, 'aktif': true},
        {'id': 5, 'nama': 'QRIS', 'jenis': 'QR Code', 'biaya': 0, 'aktif': true},
        {'id': 6, 'nama': 'GoPay', 'jenis': 'E-Wallet', 'biaya': 1500, 'aktif': false},
      ]);
    }
    if (r.headers['Authorization'] != 'Bearer token-sarah' || tolakToken) {
      return _json({'message': 'Unauthenticated.'}, 401);
    }
    if (r.method == 'POST' && jalur == '/akun/keluar') return _json({'pesan': 'ok'});
    if (r.method == 'POST' && jalur == '/akun/pemesanan/hitung') {
      final alasan = _alasanPromo(isi);
      return _json({
        ..._rincian(isi, pakaiPromo: isi['kode_promo'] != null && alasan == null),
        'promoGalat': alasan,
      });
    }
    if (r.method == 'POST' && jalur == '/akun/pemesanan') {
      if (kodeGagalBuat != null) return _json({'message': 'Server Error'}, kodeGagalBuat!);
      if (jawabanAneh) return _json({'pesan': 'ok'});
      final alasan = _alasanPromo(isi);
      if (alasan != null) return _json({'message': alasan, 'errors': {'kode_promo': [alasan]}}, 422);
      if (isi['kode_promo'] != null) kuotaPromo--;
      final rinci = _rincian(isi, pakaiPromo: isi['kode_promo'] != null);
      final baru = {
        'id': 100 + pesanan.length,
        'kode': '#EXP-2026-00012${pesanan.length}',
        'pengguna_id': 1,
        'nama': isi['nama'],
        'email': 'sarah.amanda@email.com',
        'hp': isi['hp'],
        'destinasi': 'Kepulauan Raja Ampat',
        'destinasi_id': isi['destinasi_id'],
        'tglPesan': '2026-11-17',
        'tglKunjung': '20 November 2026',
        'tanggalKunjungan': isi['tanggal'],
        'jumlah': rinci['jumlah'],
        'hargaSatuan': harga,
        'kodePromo': rinci['kodePromo'],
        'diskon': rinci['diskon'],
        'biayaAdmin': rinci['biayaAdmin'],
        'total': rinci['total'],
        'metode': rinci['metode'],
        'status': 'Menunggu Pembayaran',
        'subtotal': rinci['subtotal'],
      };
      pesanan.add(baru);
      return _json(baru, 201);
    }
    return _json({'message': 'Not Found'}, 404);
  });

  List<http.Request> get kePemesanan =>
      permintaan.where((r) => r.url.path.contains('/akun/pemesanan')).toList();
}

void main() {
  final auth = AuthRepository.instance;
  final repo = PesananServerRepository.instance;
  late ServerPalsu server;

  const bca = MetodePembayaran(
    kode: 'bca_va', nama: 'BCA Virtual Account', singkatan: 'BCA', keterangan: '',
    kelompok: KelompokMetode.virtualAccount, idServer: 1, biaya: 4000,
  );

  Future<DrafPesananServer> draf({int jumlah = 3}) async {
    final w = (await WisataRepository().ambilDetail(1))!;
    return DrafPesananServer(
      wisata: w,
      tanggalKunjungan: DateTime(2026, 11, 20),
      jumlahOrang: jumlah,
      namaPemesan: ' Sarah Amanda ',
      emailPemesan: 'sarah.amanda@email.com',
      teleponPemesan: '081234567890',
    );
  }

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    server = ServerPalsu();
    ApiClient.klien = server.klien;
    ApiClient.token = null;
    AuthRepository.pakaiApi = true;
    PesananServerRepository.pakaiApi = true;
    await auth.keluar();
    auth.pesanSesiBerakhir = null;
  });

  tearDown(() {
    AuthRepository.pakaiApi = false;
    PesananServerRepository.pakaiApi = false;
    PemesananRepository.sumberMetode = SumberMetodeLokal();
    ApiClient.token = null;
    ApiClient.klien = http.Client();
  });

  Future<void> masuk() => auth.masuk(
    identitas: 'sarah.amanda@email.com',
    kataSandi: 'jelajah123',
    ingatSaya: false,
  );

  test('metode pembayaran dari API membawa id server & biaya admin', () {
    final m = metodeDariApi({'id': 1, 'nama': 'BCA Virtual Account', 'jenis': 'Virtual Account', 'biaya': 4000, 'aktif': true})!;
    expect(m.idServer, 1);
    expect(m.biaya, 4000);
  });

  test('hitung: mengirim pilihan (BUKAN harga) dengan token, rincian dari server', () async {
    await masuk();
    final r = await repo.hitung(destinasiId: 1, jumlah: 3, metode: bca, kodePromo: '  ');
    final kirim = server.kePemesanan.single;
    expect(kirim.url.path, endsWith('/api/akun/pemesanan/hitung'));
    expect(kirim.headers['Authorization'], 'Bearer token-sarah');
    expect(jsonDecode(kirim.body), {'destinasi_id': 1, 'jumlah': 3, 'metode_id': 1}); // promo kosong tidak dikirim
    expect(r.subtotal, 1050000);
    expect(r.biayaAdmin, 4000);
    expect(r.total, 1054000);
    expect(r.kodePromo, isNull);
  });

  test('hitung dengan promo: diskon dari server; promo salah -> promoGalat', () async {
    await masuk();
    final r = await repo.hitung(destinasiId: 1, jumlah: 3, metode: bca, kodePromo: ' nusantara30 ');
    expect(jsonDecode(server.kePemesanan.last.body)['kode_promo'], 'nusantara30');
    expect(r.kodePromo, 'NUSANTARA30');
    expect(r.diskon, 315000);
    expect(r.total, 1050000 - 315000 + 4000);
    final salah = await repo.hitung(destinasiId: 1, jumlah: 3, metode: bca, kodePromo: 'NGAWUR');
    expect(salah.kodePromo, isNull);
    expect(salah.total, 1054000);
    expect(salah.promoGalat, 'Kode promo tidak ditemukan.');
  });

  test('buat: mengirim tanggal, nama, hp; TIDAK mengirim total', () async {
    await masuk();
    final p = await repo.buat(draf: await draf(), metode: bca, kodePromo: 'NUSANTARA30');
    final isi = jsonDecode(server.kePemesanan.single.body) as Map;
    expect(isi, {
      'destinasi_id': 1,
      'jumlah': 3,
      'metode_id': 1,
      'kode_promo': 'NUSANTARA30',
      'tanggal': '2026-11-20',
      'nama': 'Sarah Amanda',
      'hp': '081234567890',
    });
    expect(isi.containsKey('total'), isFalse);
    expect(p.kode, '#EXP-2026-000120');
    expect(p.status, 'Menunggu Pembayaran');
    expect(p.total, 739000);
    expect(p.diskon, 315000);
    expect(p.tanggalKunjungan, DateTime(2026, 11, 20));
    expect(server.kuotaPromo, 4);
  });

  test('buat: promo ditolak server (kuota habis) -> PemesananException', () async {
    await masuk();
    server.kuotaPromo = 0;
    await expectLater(
      repo.buat(draf: await draf(), metode: bca, kodePromo: 'NUSANTARA30'),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('sudah habis'))),
    );
    expect(server.pesanan, isEmpty);
  });

  test('PENGAMAN: alur lokal lama tidak bisa membuat pesanan di aplikasi sungguhan', () async {
    await masuk();
    final detail = (await WisataRepository().ambilDetailLengkap(1))!;
    final lokal = PemesananRepository.instance;
    final sebelum = lokal.pesananSaya().length;
    await expectLater(
      lokal.buatPemesanan(DrafPemesanan(
        wisata: detail.wisata,
        tanggalKunjungan: DateTime(2026, 11, 20),
        jumlahPerTiket: {detail.tiket.first.id: 2},
        daftarTiket: detail.tiket,
        namaPemesan: 'Sarah Amanda',
        emailPemesan: 'sarah.amanda@email.com',
        teleponPemesan: '081234567890',
        biayaLayanan: 0,
      )),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('alur lama'))),
    );
    expect(lokal.pesananSaya().length, sebelum); // tidak ada pesanan palsu di browser
  });

  test('PENGAMAN: jawaban server tanpa id/kode booking -> gagal, bukan sukses', () async {
    await masuk();
    server.jawabanAneh = true;
    await expectLater(
      repo.buat(draf: await draf(), metode: bca),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('tidak mengonfirmasi'))),
    );
  });

  test('server error 500 saat membuat -> PemesananException berisi kode', () async {
    await masuk();
    server.kodeGagalBuat = 500;
    await expectLater(
      repo.buat(draf: await draf(), metode: bca),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('500'))),
    );
  });

  test('belum masuk -> ditolak tanpa menghubungi server', () async {
    await expectLater(
      repo.hitung(destinasiId: 1, jumlah: 1, metode: bca),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('Masuk'))),
    );
    expect(server.permintaan, isEmpty);
  });

  test('token ditolak -> pesan & dikeluarkan dari aplikasi', () async {
    await masuk();
    server.tolakToken = true;
    await expectLater(repo.hitung(destinasiId: 1, jumlah: 1, metode: bca), throwsA(isA<PemesananException>()));
    expect(auth.sudahMasuk, isFalse);
    expect(auth.pesanSesiBerakhir, isNotNull);
  });

  testWidgets('alur lengkap: Booking -> Konfirmasi (metode + promo) -> Pesanan Dibuat', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    PemesananRepository.sumberMetode = SumberMetodeApi();
    await tester.runAsync(masuk);
    final detail = (await tester.runAsync(() => WisataRepository().ambilDetailLengkap(1)))!;

    Future<void> tunggu() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    await tester.pumpWidget(aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.booking, detail)]));
    await tunggu();

    // Mode server: satu penghitung "Jumlah Orang", email akun tidak bisa diubah.
    expect(find.text('Jumlah Orang'), findsOneWidget);
    expect(find.text('Pilih Kategori Tiket'), findsNothing);
    final hariIni = DateTime.now();
    await tester.tap(find.text(Format.hariPendek(DateTime(hariIni.year, hariIni.month, hariIni.day))).first);
    await tester.tap(find.byTooltip('Tambah Pengunjung'));
    await tester.tap(find.byTooltip('Tambah Pengunjung'));
    await tester.pump();
    expect(find.text('2 orang × ${Format.rupiah(detail.wisata.hargaMulai)}'), findsOneWidget);
    await tester.tap(find.text('Lanjutkan'));
    await tunggu();

    // Konfirmasi: metode dari API (yang aktif saja), lalu total dari server.
    expect(find.text('BCA Virtual Account'), findsOneWidget);
    expect(find.text('GoPay'), findsNothing); // nonaktif di admin
    expect(find.text('Pilih metode pembayaran untuk melihat total.'), findsOneWidget);
    await tester.tap(find.text('BCA Virtual Account'));
    await tunggu();
    expect(find.text(Format.rupiah(700000 + 4000)), findsWidgets);

    await tester.enterText(find.byType(TextField), 'nusantara30');
    await tester.tap(find.text('Pakai'));
    await tunggu();
    expect(find.text('Promo NUSANTARA30 dipakai: diskon 30%'), findsOneWidget);
    expect(find.text(Format.rupiah(700000 - 210000 + 4000)), findsWidgets);

    await tester.tap(find.text('Buat Pesanan'));
    await tunggu();
    expect(find.byType(PesananDibuatScreen), findsOneWidget);
    expect(find.text('#EXP-2026-000120'), findsOneWidget);
    expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    expect(server.pesanan.single['jumlah'], 2);
    expect(server.pesanan.single['kodePromo'], 'NUSANTARA30');
    // Tombol kembali tidak membawa ke Konfirmasi lagi (pesanan tidak dobel).
    expect(find.text('Buat Pesanan'), findsNothing);
  });

  testWidgets('server gagal menyimpan -> tetap di Konfirmasi + pesan error, TIDAK ada layar sukses', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    PemesananRepository.sumberMetode = SumberMetodeApi();
    server.kodeGagalBuat = 500;
    await tester.runAsync(masuk);
    final d = (await tester.runAsync(() => draf(jumlah: 2)))!;

    Future<void> tunggu() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    await tester.pumpWidget(aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.konfirmasi, d)]));
    await tunggu();
    await tester.tap(find.text('BCA Virtual Account'));
    await tunggu();
    await tester.tap(find.text('Buat Pesanan'));
    await tunggu();

    expect(find.byType(PesananDibuatScreen), findsNothing);
    expect(find.text('Buat Pesanan'), findsOneWidget); // masih di Konfirmasi
    expect(find.textContaining('kode 500'), findsOneWidget); // pesan error tampil
    expect(find.textContaining('VA'), findsNothing); // tidak ada nomor VA simulasi
  });
}
