// Tes Rencana Liburan Bersama — Langkah 5 (Flutter):
// daftar rencana, buat rencana, tautan undangan, dan gabung lewat kode.
// Memakai "server palsu" (MockClient), jadi TIDAK butuh server menyala.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/liburan_bersama_repository.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Server palsu yang meniru RencanaController Laravel.
/// Pengguna yang login selalu "Sarah" (id 1).
class ServerRencanaPalsu {
  final rencana = <Map<String, dynamic>>[];
  final permintaan = <http.Request>[];

  /// Grup milik Budi yang bisa diikuti dengan kode BALI2026.
  final grupBudi = {
    'id': 99,
    'nama': 'Liburan ke Bali',
    'tanggal_mulai': '2026-12-20',
    'tanggal_selesai': '2026-12-23',
    'kode_undangan': 'BALI2026',
    'peran_saya': 'Anggota',
    'anggota': [
      {'pengguna_id': 2, 'nama': 'Budi', 'peran': 'Pembuat'},
    ],
  };

  http.Response _json(Object isi, [int kode = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(isi)),
    kode,
    headers: {'content-type': 'application/json'},
  );

  Map<String, dynamic> _bentuk(Map<String, dynamic> r) => {
    ...r,
    'jumlah_anggota': (r['anggota'] as List).length,
  };

  late final klien = MockClient((r) async {
    permintaan.add(r);
    final jalur = r.url.path.replaceFirst('/api', '');
    if (r.method == 'GET' && jalur == '/akun/rencana') {
      return _json([for (final x in rencana.reversed) _bentuk(x)]);
    }
    if (r.method == 'POST' && jalur == '/akun/rencana') {
      final isi = jsonDecode(r.body) as Map<String, dynamic>;
      final baru = {
        'id': rencana.length + 1,
        'nama': isi['nama'],
        'tanggal_mulai': isi['tanggal_mulai'],
        'tanggal_selesai': isi['tanggal_selesai'],
        'kode_undangan': 'KODE000${rencana.length + 1}',
        'peran_saya': 'Pembuat',
        'anggota': [
          {'pengguna_id': 1, 'nama': 'Sarah', 'peran': 'Pembuat'},
        ],
      };
      rencana.add(baru);
      return _json(_bentuk(baru), 201);
    }
    final detail = RegExp(r'^/akun/rencana/(\d+)$').firstMatch(jalur);
    if (r.method == 'GET' && detail != null) {
      final id = int.parse(detail.group(1)!);
      final x = rencana.where((e) => e['id'] == id).firstOrNull;
      return x == null ? _json({'message': 'Rencana tidak ditemukan.'}, 404) : _json(_bentuk(x));
    }
    // Halaman Detail juga memuat usulan destinasi; di tes ini belum ada usulan.
    if (r.method == 'GET' && RegExp(r'^/akun/rencana/\d+/usulan$').hasMatch(jalur)) {
      return _json([]);
    }
    // ...dan ringkasan biaya bersama; di tes ini belum ada pengeluaran.
    if (r.method == 'GET' && RegExp(r'^/akun/rencana/\d+/pengeluaran$').hasMatch(jalur)) {
      return _json({'daftar': []});
    }
    if (r.method == 'GET' && jalur.startsWith('/akun/rencana/undangan/')) {
      final kode = jalur.split('/').last;
      if (kode != 'BALI2026') return _json({'message': 'Kode tidak ditemukan'}, 404);
      return _json({
        'id': 99,
        'nama': 'Liburan ke Bali',
        'tanggal_mulai': '2026-12-20',
        'tanggal_selesai': '2026-12-23',
        'pembuat': 'Budi',
        'jumlah_anggota': 1,
        'sudah_anggota': rencana.any((e) => e['id'] == 99),
      });
    }
    if (r.method == 'POST' && jalur == '/akun/rencana/gabung') {
      final kode = (jsonDecode(r.body) as Map)['kode'];
      if (kode != 'BALI2026') return _json({'message': 'Kode tidak ditemukan'}, 404);
      (grupBudi['anggota'] as List).add({'pengguna_id': 1, 'nama': 'Sarah', 'peran': 'Anggota'});
      rencana.add(grupBudi);
      return _json(_bentuk(grupBudi), 201);
    }
    return _json({'message': 'Not Found'}, 404);
  });
}

void main() {
  late ServerRencanaPalsu server;

  // Format tanggal Indonesia (dipakai halaman rencana) harus disiapkan dulu.
  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    server = ServerRencanaPalsu();
    ApiClient.klien = server.klien;
    ApiClient.token = 'token-sarah';
    LiburanBersamaRepository.undanganTertunda = null;
  });

  group('tautan undangan', () {
    test('kode dibaca dari alamat /gabung/KODE', () {
      expect(LiburanBersamaRepository.kodeDariAlamat('/gabung/k7p2qx9a'), 'K7P2QX9A');
      expect(LiburanBersamaRepository.kodeDariAlamat('/gabung/'), isNull);
      expect(LiburanBersamaRepository.kodeDariAlamat('/beranda'), isNull);
      expect(LiburanBersamaRepository.kodeDariAlamat(null), isNull);
    });

    test('kode dirapikan: spasi dibuang, huruf dibesarkan', () {
      expect(LiburanBersamaRepository.rapikanKode(' k7p2 qx9a '), 'K7P2QX9A');
    });

    test('tautan hanya dibuat kalau aplikasi punya alamat publik', () {
      // Di komputer sendiri (localhost): tidak ada tautan, undangan cukup kode.
      expect(
        LiburanBersamaRepository.tautanUndangan(
          'K7P2QX9A',
          alamatAplikasi: Uri.parse('http://localhost:5000/#/rencana/detail'),
        ),
        isNull,
      );
      expect(
        LiburanBersamaRepository.tautanUndangan(
          'K7P2QX9A',
          alamatAplikasi: Uri.parse('https://exploreindonesia.id/#/rencana/detail'),
        ),
        'https://exploreindonesia.id/#/gabung/K7P2QX9A',
      );
    });

    test('membuka aplikasi lewat tautan menyimpan kode, tetap mulai dari Splash', () {
      final rute = Rute.ruteAwal('/gabung/BALI2026');
      expect(rute.single.settings.name, Rute.splash);
      expect(LiburanBersamaRepository.undanganTertunda, 'BALI2026');
    });

    test('tautan yang ditempel saat aplikasi terbuka membuka halaman Gabung', () {
      expect(Rute.buatRute(const RouteSettings(name: '/gabung/BALI2026')), isNotNull);
      expect(Rute.buatRute(const RouteSettings(name: '/tidak-ada')), isNull);
    });
  });

  testWidgets('daftar kosong -> buat rencana -> detail menampilkan kode undangan', (
    tester,
  ) async {
    await tester.pumpWidget(aplikasiDi(Rute.liburanBersama));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada rencana'), findsOneWidget);

    await tester.tap(find.text('Buat Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Rencana Baru'), findsOneWidget);

    // Nama terlalu pendek ditolak sebelum dikirim ke server.
    await tester.enterText(find.byType(TextFormField), 'ab');
    await tester.tap(find.text('Buat Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Nama rencana minimal 3 huruf.'), findsOneWidget);
    expect(server.rencana, isEmpty);

    await tester.enterText(find.byType(TextFormField), 'Liburan ke Lombok');
    await tester.tap(find.text('Buat Rencana'));
    await tester.pumpAndSettle();

    // Langsung masuk ke Detail: kode undangan & anggota tampil.
    expect(server.rencana.single['nama'], 'Liburan ke Lombok');
    expect(find.text('KODE0001'), findsOneWidget);
    expect(find.text('Kirim Undangan'), findsOneWidget);
    // Anggota & tombol hapus ada di bawah kartu voting dan biaya: gulir dulu.
    await tester.scrollUntilVisible(
      find.text('Hapus Rencana'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sarah'), findsOneWidget);
    expect(find.text('Hapus Rencana'), findsOneWidget);

    // Kembali: daftar otomatis memuat rencana baru.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Liburan ke Lombok'), findsOneWidget);
    expect(find.text('1 anggota'), findsOneWidget);
  });

  testWidgets('gabung lewat kode undangan', (tester) async {
    // Kode diketik manual (pengguna sudah login: token terisi di setUp).
    await tester.pumpWidget(aplikasiDi(Rute.gabungLiburanBersama));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'salah');
    await tester.tap(find.text('Cari Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Kode undangan tidak ditemukan. Periksa lagi kodenya.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'bali 2026');
    await tester.tap(find.text('Cari Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Liburan ke Bali'), findsOneWidget);
    expect(find.text('Dibuat oleh Budi'), findsOneWidget);

    await tester.tap(find.text('Gabung Sekarang'));
    await tester.pumpAndSettle();
    expect(server.rencana.single['id'], 99);
    // Pindah ke Detail rencana Budi, Sarah tercatat sebagai Anggota.
    expect(find.text('BALI2026'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Keluar dari Rencana'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Keluar dari Rencana'), findsOneWidget);
  });
}
