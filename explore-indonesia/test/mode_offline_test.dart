// Tes Mode Perjalanan Offline: unduh, buka tanpa internet, "refresh",
// hapus, simpan e-tiket, dan sinkronisasi saat internet kembali.
// Server memakai "server palsu" (MockClient), destinasi memakai data contoh.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/offline_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/pesanan_server_repository.dart';
import 'package:explore_indonesia/data/rencana_repository.dart';
import 'package:explore_indonesia/data/status_koneksi.dart';
import 'package:explore_indonesia/models/data_offline.dart';
import 'package:explore_indonesia/models/pesanan_server.dart';
import 'package:explore_indonesia/models/wisata.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seperti aplikasiDi() di bantu_tes.dart, tetapi memakai TEMA ASLI
/// aplikasi (ukuran tombol dari tema bisa membuat tata letak gagal).
Widget aplikasiBertema(String rute, [Object? argumen]) => MaterialApp(
  theme: AppTheme.light,
  routes: Rute.semua,
  onGenerateInitialRoutes: (_) => [
    MaterialPageRoute(
      builder: Rute.semua[rute]!,
      settings: RouteSettings(name: rute, arguments: argumen),
    ),
  ],
);

const idBromo = 2; // 'TN Bromo Tengger Semeru' di data contoh

Map<String, dynamic> baris(int id, String status) => {
  'id': id,
  'kode': '#EXP-2026-0000$id',
  'nama': 'Sarah Amanda',
  'email': 'sarah.amanda@email.com',
  'hp': '081234567890',
  'destinasi': 'TN Bromo Tengger Semeru',
  'destinasi_id': idBromo,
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
  'ulasan': null,
};

class ServerPalsu {
  final pesanan = {
    41: baris(41, 'Dikonfirmasi'),
    42: baris(42, 'Menunggu Pembayaran'),
  };

  /// true = server tidak bisa dihubungi (seperti internet putus).
  bool mati = false;

  http.Response _json(Object isi, [int kode = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(isi)),
    kode,
    headers: {'content-type': 'application/json'},
  );

  late final klien = MockClient((r) async {
    if (mati) throw http.ClientException('jaringan putus');
    final jalur = r.url.path.replaceFirst('/api', '');
    if (r.method == 'POST' && jalur == '/akun/masuk') {
      return _json({
        'token': 'token-sarah',
        'pengguna': {
          'id': 1,
          'nama': 'Sarah Amanda',
          'email': 'sarah.amanda@email.com',
          'hp': '081234567890',
        },
      });
    }
    if (r.headers['Authorization'] != 'Bearer token-sarah') {
      return _json({'message': 'Unauthenticated.'}, 401);
    }
    if (jalur == '/akun/pemesanan') return _json(pesanan.values.toList());
    final m = RegExp(r'^/akun/pemesanan/(\d+)(/etiket)?$').firstMatch(jalur);
    final p = m == null ? null : pesanan[int.parse(m.group(1)!)];
    if (p == null) return _json({'message': 'Not Found'}, 404);
    if (m!.group(2) == null) return _json(p);
    if (p['status'] != 'Dikonfirmasi' && p['status'] != 'Selesai') {
      return _json({'message': 'E-tiket belum tersedia.'}, 422);
    }
    return _json({
      'kode': p['kode'],
      'destinasi': p['destinasi'],
      'tglKunjung': p['tglKunjung'],
      'tanggalKunjungan': p['tanggalKunjungan'],
      'jumlah': p['jumlah'],
      'nama': p['nama'],
      'status': p['status'],
      'berlaku': p['status'] == 'Dikonfirmasi',
      'isiQr': 'EXPLORE-INDONESIA|${p['kode']}|${p['id']}',
    });
  });
}

void main() {
  final auth = AuthRepository.instance;
  final offline = OfflineRepository.instance;
  final koneksi = StatusKoneksi.instance;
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
    PesananServerRepository.instance.bersihkan();
    offline.bersihkan();
    koneksi.setelUlang();
    await auth.masuk(
      identitas: 'sarah.amanda@email.com',
      kataSandi: 'jelajah123',
      ingatSaya: true,
    );
  });

  tearDown(() async {
    koneksi.setelUlang();
    AuthRepository.pakaiApi = false;
    PesananServerRepository.pakaiApi = false;
    ApiClient.token = null;
    ApiClient.klien = http.Client();
    PesananServerRepository.instance.bersihkan();
    offline.bersihkan();
  });

  PesananServer pesanan(int id) => PesananServer.fromJson(server.pesanan[id]!);

  test('unduh saat online: info, rencana, dan e-tiket tersimpan di penyimpanan lokal', () async {
    final langkah = <double>[];
    final d = await offline.unduhDestinasi(
      idBromo,
      progres: (nilai, _) => langkah.add(nilai),
    );

    expect(d.nama, 'TN Bromo Tengger Semeru');
    expect(d.jamOperasional, isNotEmpty);
    expect(d.rencana.map((r) => r.pesananId), containsAll([41, 42]));
    expect(langkah.last, 1.0); // progres sampai 100%
    // Hanya pesanan Dikonfirmasi yang punya e-tiket.
    expect(offline.tiket.map((t) => t.pesananId), [41]);
    expect(offline.tiket.single.berlaku, isTrue);

    // Benar-benar tertulis di penyimpanan lokal (localStorage di Chrome),
    // per akun, tanpa email/HP/token.
    final teks = PenyimpananLokal.bacaTeks('offline_perjalanan_v1_1')!;
    expect(teks, contains('TN Bromo Tengger Semeru'));
    expect(teks, isNot(contains('081234567890')));
    expect(teks, isNot(contains('token-sarah')));
    expect(offline.ukuranByte, greaterThan(0));
  });

  test(
    'offline: data tetap terbaca setelah "refresh" (memori dikosongkan)',
    () async {
      await offline.unduhDestinasi(idBromo);
      koneksi.atur(false);
      server.mati = true;

      // Seperti menutup lalu membuka aplikasi: isi memori hilang, dibaca
      // ulang dari penyimpanan lokal.
      offline.bersihkan();
      expect(offline.cariDestinasi(idBromo)?.nama, 'TN Bromo Tengger Semeru');
      expect(offline.cariTiket(41)?.kode, '#EXP-2026-000041');

      // Mengunduh / memperbarui butuh internet.
      await expectLater(
        offline.unduhDestinasi(1),
        throwsA(isA<OfflineException>()),
      );
      await expectLater(
        offline.perbaruiSemua(),
        throwsA(isA<OfflineException>()),
      );
    },
  );

  test(
    'hapus unduhan: destinasi dan e-tiketnya hilang dari perangkat',
    () async {
      await offline.unduhDestinasi(idBromo);
      await offline.hapusDestinasi(idBromo);
      expect(offline.kosong, isTrue);
      offline.bersihkan();
      expect(offline.kosong, isTrue);
    },
  );

  test('e-tiket: hanya yang diterbitkan server yang bisa disimpan', () async {
    final t = await offline.simpanTiket(pesanan(41));
    expect(t.berlaku, isTrue);
    await expectLater(
      offline.simpanTiket(pesanan(42)),
      throwsA(isA<OfflineException>()),
    );
    expect(offline.tiketTersimpan(42), isFalse);
  });

  test('sinkron: status tiket mengikuti server, tidak pernah dibuat berlaku sendiri', () async {
    await offline.simpanTiket(pesanan(41));

    // Server tidak bisa dihubungi: data lama dipertahankan.
    server.mati = true;
    var hasil = await offline.perbaruiSemua();
    expect(hasil.gagal, 1);
    expect(offline.cariTiket(41)!.berlaku, isTrue);

    // Admin membatalkan pesanan: salinan ikut status server.
    server.mati = false;
    server.pesanan[41]!['status'] = 'Dibatalkan';
    hasil = await offline.perbaruiSemua();
    expect(hasil.gagal, 0);
    expect(offline.cariTiket(41)!.berlaku, isFalse);
    expect(offline.cariTiket(41)!.status, 'Dibatalkan');
    expect(offline.terakhirSinkron, isNotNull);

    // Server lalu mengonfirmasi lagi: baru berlaku setelah dicek ke server.
    server.pesanan[41]!['status'] = 'Dikonfirmasi';
    await offline.perbaruiSemua();
    expect(offline.cariTiket(41)!.berlaku, isTrue);
  });

  test('koneksi kembali: aksi sinkronisasi dijalankan', () {
    var dipanggil = 0;
    koneksi.saatKembaliOnline(() => dipanggil++);
    koneksi.atur(false);
    expect(dipanggil, 0);
    koneksi.atur(true);
    expect(dipanggil, 1);
  });

  testWidgets('halaman Mode Offline: tampil tanpa internet + Hapus Unduhan', (
    tester,
  ) async {
    await tester.runAsync(() => offline.unduhDestinasi(idBromo));
    koneksi.atur(false);
    server.mati = true;

    await tester.pumpWidget(aplikasiBertema(Rute.modeOffline));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('lencana-offline')), findsOneWidget);
    expect(find.text('Anda Sedang Offline'), findsOneWidget);
    expect(find.text('TN Bromo Tengger Semeru'), findsWidgets);
    final kartuTiket = find.textContaining('#EXP-2026-000041');
    await tester.scrollUntilVisible(
      kartuTiket,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(kartuTiket, findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('buka-offline-$idBromo')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );

    // Buka Informasi -> halaman info offline.
    await tester.tap(find.byKey(const ValueKey('buka-offline-$idBromo')));
    await tester.pumpAndSettle();
    expect(find.text('Informasi Offline'), findsOneWidget);
    expect(find.text('Jam Operasional'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pesanan Kunjungan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pesanan Kunjungan'), findsOneWidget);
    expect(find.textContaining('#EXP-2026-000042'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Hapus Unduhan + konfirmasi.
    await tester.tap(find.byKey(const ValueKey('hapus-offline-$idBromo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
    expect(offline.cariDestinasi(idBromo), isNull);
  });

  testWidgets('E-tiket offline tampil dari penyimpanan lokal', (tester) async {
    await tester.runAsync(() => offline.simpanTiket(pesanan(41)));
    koneksi.atur(false);
    await tester.pumpWidget(aplikasiBertema(Rute.eTiketOffline, 41));
    await tester.pumpAndSettle();
    expect(find.text('#EXP-2026-000041'), findsOneWidget);
    expect(find.text('Berlaku'), findsOneWidget);
  });

  // ---------------- Kontak pengelola ----------------

  test('kontak pengelola: dibaca dari API dan ikut disimpan offline', () {
    final w = Wisata.dariDestinasiApi(
      {
        'id': idBromo,
        'nama': 'TN Bromo Tengger Semeru',
        'kategori': 'Alam',
        'kontak': ' +62 812-3456-7890 (Balai TN Bromo) ',
      },
      idKategori: const {'Alam': 1},
    );
    expect(w.kontak, '+62 812-3456-7890 (Balai TN Bromo)');

    final d = DestinasiOffline.dariWisata(
      w,
      namaKategori: 'Alam',
      rencana: const [],
      diunduhPada: DateTime(2026, 12, 7),
      diperbaruiPada: DateTime(2026, 12, 7),
    );
    final lagi = DestinasiOffline.fromJson(
      jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>,
    );
    expect(lagi.kontak, '+62 812-3456-7890 (Balai TN Bromo)');

    // Arsip lama (sebelum ada kolom kontak) tetap terbaca.
    final lama = Map<String, dynamic>.from(d.toJson())..remove('kontak');
    expect(DestinasiOffline.fromJson(lama).kontak, '');
  });

  testWidgets('Info Offline menampilkan kontak pengelola tanpa internet', (
    tester,
  ) async {
    await tester.runAsync(() => offline.unduhDestinasi(idBromo));
    // Tulis kontak ke arsip, lalu baca ulang (seperti setelah refresh).
    final arsip = Map<String, dynamic>.from(
      PenyimpananLokal.bacaJson('offline_perjalanan_v1_1') as Map,
    );
    (arsip['destinasi'] as List).first['kontak'] = '+62 811-2233-4455';
    await tester.runAsync(
      () => PenyimpananLokal.simpanJson('offline_perjalanan_v1_1', arsip),
    );
    offline.bersihkan();
    koneksi.atur(false);
    server.mati = true;

    await tester.pumpWidget(aplikasiBertema(Rute.infoOffline, idBromo));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('kontak-pengelola-offline')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('+62 811-2233-4455'), findsOneWidget);
  });

  // ---------------- Jadwal Rencana Perjalanan ----------------

  testWidgets('jadwal Rencana Perjalanan tampil dan bisa dibuka saat offline', (
    tester,
  ) async {
    final jadwal = RencanaRepository.instance;
    late int idRencana;
    await tester.runAsync(() async {
      await offline.unduhDestinasi(idBromo);
      final r = await jadwal.buat(
        judul: 'Liburan Jawa Timur',
        tanggalMulai: DateTime(2026, 12, 20),
        jumlahHari: 2,
      );
      idRencana = r.id;
      await jadwal.tambahKunjungan(
        rencanaId: r.id,
        hari: 2,
        wisataId: idBromo,
        namaWisata: 'TN Bromo Tengger Semeru',
        lokasi: 'Jawa Timur',
        fotoUtama: '',
        hargaTiket: 350000,
      );
    });
    koneksi.atur(false);
    server.mati = true;

    // Halaman Mode Offline: bagian jadwal + isi tiap hari.
    await tester.pumpWidget(aplikasiBertema(Rute.modeOffline));
    await tester.pumpAndSettle();
    final tombolJadwal = find.byKey(ValueKey('buka-jadwal-offline-$idRencana'));
    await tester.scrollUntilVisible(
      tombolJadwal,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Jadwal Rencana Perjalanan'), findsOneWidget);
    expect(find.text('Liburan Jawa Timur'), findsOneWidget);
    expect(find.text('Hari 2: TN Bromo Tengger Semeru'), findsOneWidget);

    // Buka Jadwal -> halaman jadwal lengkap, tanpa internet.
    await tester.tap(tombolJadwal);
    await tester.pumpAndSettle();
    expect(find.text('Liburan Jawa Timur'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Info Offline destinasi menunjukkan hari kunjungannya di jadwal.
    // (UniqueKey: aplikasi dibuat baru, bukan memakai ulang yang lama.)
    await tester.pumpWidget(
      KeyedSubtree(
        key: UniqueKey(),
        child: aplikasiBertema(Rute.infoOffline, idBromo),
      ),
    );
    await tester.pumpAndSettle();
    final barisJadwal = find.byKey(
      ValueKey('jadwal-info-offline-$idRencana-2'),
    );
    await tester.scrollUntilVisible(
      barisJadwal,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Hari 2 •'), findsOneWidget);

    await tester.runAsync(() => jadwal.hapus(idRencana));
  });
}
