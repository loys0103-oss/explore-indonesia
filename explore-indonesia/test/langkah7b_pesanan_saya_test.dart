// Tes Langkah 7 Bagian B: "Saya sudah bayar", konfirmasi admin, dan
// Pesanan Saya dari API. Memakai "server palsu" (MockClient).
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/pesanan_server_repository.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/pesanan/detail_pesanan_server_screen.dart';
import 'package:explore_indonesia/screens/pesanan/pesanan_saya_server.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> baris(int id, String kode, String status, {String destinasi = 'TN Bromo Tengger Semeru', int total = 704000}) => {
  'id': id,
  'kode': kode,
  'pengguna_id': 1,
  'nama': 'Sarah Amanda',
  'email': 'sarah.amanda@email.com',
  'hp': '081234567890',
  'destinasi': destinasi,
  'destinasi_id': 2,
  'tglPesan': '2026-11-17',
  'tglKunjung': '20 November 2026',
  'tanggalKunjungan': '2026-11-20',
  'jumlah': 2,
  'hargaSatuan': 350000,
  'kodePromo': null,
  'diskon': 0,
  'biayaAdmin': 4000,
  'total': total,
  'metode': 'BCA Virtual Account',
  'status': status,
  'subtotal': 700000,
};

/// Server palsu: pesanan Sarah + alamat bayar.
class ServerPalsu {
  final pesanan = <Map<String, dynamic>>[
    baris(12, '#EXP-2026-000012', 'Menunggu Pembayaran'),
    baris(11, '#EXP-2026-000011', 'Dikonfirmasi', destinasi: 'Candi Borobudur'),
    // Pesanan lama dari seeder: tanpa rincian harga.
    {...baris(2, '#EXP-2025-0517', 'Selesai', destinasi: 'Kepulauan Raja Ampat', total: 3325000), 'hargaSatuan': null, 'tanggalKunjungan': null, 'tglKunjung': '20 Juli 2025'},
  ];
  final permintaan = <http.Request>[];
  bool mati = false;

  http.Response _json(Object isi, [int kode = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(isi)),
    kode,
    headers: {'content-type': 'application/json'},
  );

  /// Admin menekan tombol (Konfirmasi / Tolak / Tandai Selesai).
  void adminUbah(int id, String status) =>
      pesanan.firstWhere((p) => p['id'] == id)['status'] = status;

  late final klien = MockClient((r) async {
    if (mati) throw http.ClientException('server mati');
    permintaan.add(r);
    final jalur = r.url.path.replaceFirst('/api', '');
    if (r.method == 'POST' && jalur == '/akun/masuk') {
      return _json({'token': 'token-sarah', 'pengguna': {'id': 1, 'nama': 'Sarah Amanda', 'email': 'sarah.amanda@email.com', 'hp': '081234567890'}});
    }
    if (r.headers['Authorization'] != 'Bearer token-sarah') return _json({'message': 'Unauthenticated.'}, 401);
    if (r.method == 'POST' && jalur == '/akun/keluar') return _json({'pesan': 'ok'});
    if (r.method == 'GET' && jalur == '/akun/pemesanan') return _json(pesanan);
    final satu = RegExp(r'^/akun/pemesanan/(\d+)(/bayar)?$').firstMatch(jalur);
    if (satu != null) {
      final p = pesanan.where((x) => x['id'] == int.parse(satu.group(1)!)).firstOrNull;
      if (p == null) return _json({'message': 'Not Found'}, 404);
      if (satu.group(2) == null && r.method == 'GET') return _json(p);
      if (satu.group(2) != null && r.method == 'POST') {
        if (p['status'] != 'Menunggu Pembayaran') {
          final pesan = 'Pesanan ini berstatus "${p['status']}", jadi tidak bisa ditandai sudah dibayar.';
          return _json({'message': pesan, 'errors': {'status': [pesan]}}, 422);
        }
        p['status'] = 'Menunggu Konfirmasi';
        return _json(p);
      }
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
    DetailPesananServerScreen.intervalPantau = const Duration(seconds: 15);
    ApiClient.token = null;
    ApiClient.klien = http.Client();
    repo.bersihkan();
  });

  Future<void> masuk() => auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: false);

  test('muatSemua: GET /akun/pemesanan dengan token', () async {
    await masuk();
    final daftar = await repo.muatSemua();
    expect(server.permintaan.last.headers['Authorization'], 'Bearer token-sarah');
    expect(daftar.map((p) => p.kode), ['#EXP-2026-000012', '#EXP-2026-000011', '#EXP-2025-0517']);
    expect(daftar.last.hargaSatuan, 0); // pesanan lama tanpa rincian
    expect(repo.jumlahAktif, 2); // Menunggu Pembayaran + Dikonfirmasi
    expect(repo.jumlahDestinasiSelesai, 1);
  });

  test('sudahBayar: POST /akun/pemesanan/{id}/bayar -> Menunggu Konfirmasi, daftar ikut berubah', () async {
    await masuk();
    await repo.muatSemua();
    final p = await repo.sudahBayar(12);
    expect(server.permintaan.last.method, 'POST');
    expect(server.permintaan.last.url.path, endsWith('/api/akun/pemesanan/12/bayar'));
    expect(p.status, 'Menunggu Konfirmasi');
    expect(repo.daftar!.first.status, 'Menunggu Konfirmasi');
  });

  test('bayar pesanan yang sudah Dikonfirmasi -> pesan dari server', () async {
    await masuk();
    await expectLater(
      repo.sudahBayar(11),
      throwsA(isA<PemesananException>().having((e) => e.pesan, 'pesan', contains('"Dikonfirmasi"'))),
    );
  });

  test('ambil: membaca status terbaru (admin sudah Konfirmasi)', () async {
    await masuk();
    await repo.sudahBayar(12);
    server.adminUbah(12, 'Dikonfirmasi');
    expect((await repo.ambil(12)).status, 'Dikonfirmasi');
  });

  test('ganti akun -> daftar pesanan akun sebelumnya dilupakan', () async {
    await masuk();
    await repo.muatSemua();
    expect(repo.daftar, isNotNull);
    await auth.keluar();
    expect(repo.jumlahAktif, 0);
    expect(repo.daftar, isNull);
  });

  test('server mati -> PemesananException', () async {
    await masuk();
    server.mati = true;
    await expectLater(repo.muatSemua(), throwsA(isA<PemesananException>()));
  });

  Future<void> tunggu(WidgetTester tester, [int kali = 6]) async {
    for (var i = 0; i < kali; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  // `home` dipakai sebagai halaman "/", jadi rute Splash ("/") dibuang.
  Widget layarPesananSaya() => MaterialApp(
    routes: {...Rute.semua}..remove(Rute.splash),
    home: Scaffold(body: PesananSayaServer(onBukaJelajah: () {})),
  );

  testWidgets('Pesanan Saya: tab Aktif & Riwayat dari server', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(masuk);
    await tester.pumpWidget(layarPesananSaya());
    await tunggu(tester);

    expect(find.text('Aktif (2)'), findsOneWidget);
    expect(find.text('Riwayat (1)'), findsOneWidget);
    expect(find.text('#EXP-2026-000012'), findsOneWidget);
    expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    expect(find.text('Dikonfirmasi'), findsOneWidget);

    await tester.tap(find.text('Riwayat (1)'));
    await tunggu(tester);
    expect(find.text('#EXP-2025-0517'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
  });

  testWidgets('alur Bagian B: Saya sudah bayar -> admin Konfirmasi -> status berubah sendiri', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    DetailPesananServerScreen.intervalPantau = const Duration(seconds: 1);
    await tester.runAsync(masuk);
    await tester.pumpWidget(layarPesananSaya());
    await tunggu(tester);

    await tester.tap(find.text('#EXP-2026-000012'));
    await tunggu(tester);
    expect(find.byType(DetailPesananServerScreen), findsOneWidget);
    expect(find.textContaining('lalu tekan "Saya sudah bayar"'), findsOneWidget);

    await tester.tap(find.text('Saya sudah bayar'));
    await tunggu(tester, 3);
    expect(find.text('Sudah membayar?'), findsOneWidget);
    await tester.tap(find.text('Ya, sudah bayar'));
    await tunggu(tester);
    expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
    expect(find.text('Saya sudah bayar'), findsNothing); // tombol hilang
    expect(server.pesanan.first['status'], 'Menunggu Konfirmasi');

    // Admin menekan Konfirmasi di web admin...
    server.adminUbah(12, 'Dikonfirmasi');
    // ...halaman memeriksa server sendiri (tiap intervalPantau).
    await tester.pump(const Duration(seconds: 1));
    await tunggu(tester);
    expect(find.text('Dikonfirmasi'), findsWidgets);
    expect(find.textContaining('sudah dikonfirmasi admin'), findsOneWidget);

    // Kembali ke daftar: status di kartu ikut berubah.
    await tester.pageBack();
    await tunggu(tester);
    expect(find.text('Menunggu Pembayaran'), findsNothing);
    expect(find.text('Dikonfirmasi'), findsNWidgets(2));
  });

  testWidgets('Pesanan Saya: server mati -> pesan + Coba Lagi', (tester) async {
    await tester.runAsync(masuk);
    server.mati = true;
    await tester.pumpWidget(layarPesananSaya());
    await tunggu(tester);
    expect(find.text('Pesanan gagal dimuat'), findsOneWidget);
    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);

    server.mati = false;
    await tester.tap(find.text('Coba Lagi'));
    await tunggu(tester);
    expect(find.text('Aktif (2)'), findsOneWidget);
  });
}
