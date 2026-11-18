// Tes Langkah 7 Bagian C: E-Tiket (pesanan Dikonfirmasi) dan ulasan
// (pesanan Selesai). Memakai "server palsu" (MockClient).
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/pesanan_server_repository.dart';
import 'package:explore_indonesia/models/pesanan_server.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/etiket/e_tiket_server_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

Map<String, dynamic> baris(int id, String status) => {
  'id': id,
  'kode': '#EXP-2026-0000$id',
  'pengguna_id': 1,
  'nama': 'Sarah Amanda',
  'email': 'sarah.amanda@email.com',
  'hp': '081234567890',
  'destinasi': 'TN Bromo Tengger Semeru',
  'destinasi_id': 2,
  'tglPesan': '2026-11-17',
  'tglKunjung': '20 November 2026',
  'tanggalKunjungan': '2026-11-20',
  'jumlah': 2,
  'hargaSatuan': 350000,
  'kodePromo': null,
  'diskon': 0,
  'biayaAdmin': 0,
  'total': 700000,
  'metode': 'QRIS',
  'status': status,
  'subtotal': 700000,
  'ulasan': null,
};

class ServerPalsu {
  final pesanan = {
    31: baris(31, 'Menunggu Konfirmasi'),
    32: baris(32, 'Dikonfirmasi'),
    33: baris(33, 'Selesai'),
  };
  final ulasanMasuk = <Map<String, dynamic>>[]; // isi tabel ulasan (menu admin)
  final permintaan = <http.Request>[];

  http.Response _json(Object isi, [int kode = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(isi)),
    kode,
    headers: {'content-type': 'application/json'},
  );

  http.Response _galat(String pesan) => _json({'message': pesan, 'errors': {'status': [pesan]}}, 422);

  late final klien = MockClient((r) async {
    permintaan.add(r);
    final jalur = r.url.path.replaceFirst('/api', '');
    if (r.method == 'POST' && jalur == '/akun/masuk') {
      return _json({'token': 'token-sarah', 'pengguna': {'id': 1, 'nama': 'Sarah Amanda', 'email': 'sarah.amanda@email.com', 'hp': '081234567890'}});
    }
    if (r.headers['Authorization'] != 'Bearer token-sarah') return _json({'message': 'Unauthenticated.'}, 401);
    if (r.method == 'POST' && jalur == '/akun/keluar') return _json({'pesan': 'ok'});
    if (r.method == 'GET' && jalur == '/akun/pemesanan') return _json(pesanan.values.toList());
    final m = RegExp(r'^/akun/pemesanan/(\d+)(?:/(etiket|ulasan))?$').firstMatch(jalur);
    final p = m == null ? null : pesanan[int.parse(m.group(1)!)];
    if (p == null) return _json({'message': 'Not Found'}, 404);
    switch ((r.method, m!.group(2))) {
      case ('GET', null):
        return _json(p);
      case ('GET', 'etiket'):
        if (p['status'] != 'Dikonfirmasi' && p['status'] != 'Selesai') {
          return _galat('E-tiket belum tersedia. E-tiket terbit setelah pembayaran dikonfirmasi admin (status sekarang: ${p['status']}).');
        }
        return _json({
          'kode': p['kode'], 'destinasi': p['destinasi'], 'tglKunjung': p['tglKunjung'],
          'tanggalKunjungan': p['tanggalKunjungan'], 'jumlah': p['jumlah'], 'nama': p['nama'],
          'status': p['status'], 'berlaku': p['status'] == 'Dikonfirmasi',
          'isiQr': 'EXPLORE-INDONESIA|${p['kode']}|${p['id']}',
        });
      case ('POST', 'ulasan'):
        if (p['status'] != 'Selesai') return _galat('Ulasan bisa ditulis setelah kunjungan ditandai Selesai oleh admin.');
        if (p['ulasan'] != null) return _galat('Pesanan ini sudah kamu ulas.');
        final isi = jsonDecode(r.body) as Map;
        final u = {'id': 90, 'rating': isi['rating'], 'komentar': isi['komentar'], 'tanggal': '2026-11-21', 'status': 'Disembunyikan'};
        ulasanMasuk.add({...u, 'nama': 'Sarah Amanda', 'destinasi': p['destinasi'], 'pemesanan_id': p['id']});
        p['ulasan'] = u;
        return _json(p, 201);
    }
    return _json({'message': 'Not Found'}, 404);
  });
}

void main() {
  final auth = AuthRepository.instance;
  final repo = PesananServerRepository.instance;
  late ServerPalsu server;

  setUpAll(() async => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    server = ServerPalsu();
    ApiClient.klien = server.klien;
    ApiClient.token = null;
    AuthRepository.pakaiApi = true;
    PesananServerRepository.pakaiApi = true;
    await auth.keluar();
    repo.bersihkan();
  });

  tearDown(() {
    AuthRepository.pakaiApi = false;
    PesananServerRepository.pakaiApi = false;
    ApiClient.token = null;
    ApiClient.klien = http.Client();
    repo.bersihkan();
  });

  Future<void> masuk() => auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: false);
  PesananServer pesanan(int id) => PesananServer.fromJson(server.pesanan[id]!);

  test('model: punyaETiket & bolehDiulas mengikuti status dan ulasan', () {
    expect(pesanan(31).punyaETiket, isFalse);
    expect(pesanan(32).punyaETiket, isTrue);
    expect(pesanan(32).bolehDiulas, isFalse);
    expect(pesanan(33).bolehDiulas, isTrue);
    server.pesanan[33]!['ulasan'] = {'id': 1, 'rating': 4, 'komentar': 'Bagus sekali', 'tanggal': '2026-11-21', 'status': 'Tampil'};
    final sudah = pesanan(33);
    expect(sudah.bolehDiulas, isFalse);
    expect(sudah.ulasan!.rating, 4);
    expect(sudah.ulasan!.tampil, isTrue);
  });

  test('E-tiket: Dikonfirmasi -> berlaku; belum dikonfirmasi -> pesan server', () async {
    await masuk();
    final t = await repo.ambilETiket(32);
    expect(server.permintaan.last.url.path, endsWith('/api/akun/pemesanan/32/etiket'));
    expect(t.kode, '#EXP-2026-000032');
    expect(t.berlaku, isTrue);
    expect(t.isiQr, contains('#EXP-2026-000032'));
    expect((await repo.ambilETiket(33)).berlaku, isFalse); // Selesai = sudah dipakai
    await expectLater(
      repo.ambilETiket(31),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('belum tersedia'))),
    );
  });

  test('ulasan: POST rating & komentar (dirapikan), pesanan membawa ulasan', () async {
    await masuk();
    await repo.muatSemua();
    final p = await repo.kirimUlasan(33, rating: 5, komentar: '  Sunrise-nya indah sekali!  ');
    expect(jsonDecode(server.permintaan.last.body), {'rating': 5, 'komentar': 'Sunrise-nya indah sekali!'});
    expect(p.ulasan!.status, 'Disembunyikan');
    expect(server.ulasanMasuk.single['destinasi'], 'TN Bromo Tengger Semeru');
    expect(repo.daftar!.firstWhere((x) => x.id == 33).ulasan, isNotNull);
    await expectLater(
      repo.kirimUlasan(33, rating: 4, komentar: 'Ulasan kedua untuk pesanan sama'),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', 'Pesanan ini sudah kamu ulas.')),
    );
  });

  test('ulasan untuk pesanan yang belum Selesai -> ditolak server', () async {
    await masuk();
    await expectLater(
      repo.kirimUlasan(32, rating: 5, komentar: 'Belum berkunjung tapi ingin mengulas'),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('Selesai'))),
    );
    expect(server.ulasanMasuk, isEmpty);
  });

  Future<void> tunggu(WidgetTester tester, [int kali = 6]) async {
    for (var i = 0; i < kali; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('Detail Dikonfirmasi -> Lihat E-Tiket -> kode booking & Berlaku', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(masuk);
    await tester.pumpWidget(aplikasiDenganTumpukan([(Rute.detailPesananServer, pesanan(32))]));
    await tunggu(tester);
    expect(find.text('Saya sudah bayar'), findsNothing);
    expect(find.textContaining('E-tiketmu sudah terbit'), findsOneWidget);

    await tester.tap(find.text('Lihat E-Tiket'));
    await tunggu(tester);
    expect(find.byType(ETiketServerScreen), findsOneWidget);
    expect(find.text('#EXP-2026-000032'), findsOneWidget);
    expect(find.text('Berlaku'), findsOneWidget);
    expect(find.text('2 orang'), findsOneWidget);
  });

  testWidgets('E-Tiket untuk pesanan belum dikonfirmasi -> "belum tersedia" (tanpa QR)', (tester) async {
    await tester.runAsync(masuk);
    await tester.pumpWidget(aplikasiDenganTumpukan([(Rute.eTiketServer, pesanan(31))]));
    await tunggu(tester);
    expect(find.text('E-tiket belum tersedia'), findsOneWidget);
    expect(find.textContaining('Menunggu Konfirmasi'), findsOneWidget);
    expect(find.text('#EXP-2026-000031'), findsNothing);
  });

  testWidgets('Detail Selesai -> Tulis Ulasan -> terkirim, menunggu ditinjau admin', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(masuk);
    await tester.pumpWidget(aplikasiDenganTumpukan([(Rute.detailPesananServer, pesanan(33))]));
    await tunggu(tester);
    expect(find.text('Bagaimana kunjunganmu?'), findsOneWidget);
    expect(find.text('Lihat E-Tiket'), findsOneWidget); // e-tiket lama tetap bisa dilihat

    await tester.tap(find.text('Tulis Ulasan'));
    await tunggu(tester, 4);
    // Tanpa bintang -> pesan, tidak dikirim ke server.
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pump();
    expect(find.text('Pilih rating 1 sampai 5 bintang.'), findsOneWidget);
    expect(server.ulasanMasuk, isEmpty);

    await tester.tap(find.byTooltip('4 bintang'));
    await tester.enterText(find.byType(TextField), 'Kabut paginya cantik, pemandu ramah.');
    await tester.tap(find.text('Kirim Ulasan'));
    await tunggu(tester);

    expect(find.text('Ulasanmu'), findsOneWidget);
    expect(find.text('Kabut paginya cantik, pemandu ramah.'), findsOneWidget);
    expect(find.textContaining('Menunggu ditinjau admin'), findsOneWidget);
    expect(find.text('Tulis Ulasan'), findsNothing); // tidak bisa dua kali
    expect(server.ulasanMasuk.single['rating'], 4);
  });
}
