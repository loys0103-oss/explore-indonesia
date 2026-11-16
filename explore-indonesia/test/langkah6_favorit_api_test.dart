// Tes Langkah 6: favorit lewat API Laravel (GET/POST/DELETE /akun/favorit).
// Memakai "server palsu" (MockClient), jadi TIDAK butuh server menyala.
// Data wisata tetap dari data contoh (lihat flutter_test_config.dart).
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/favorit_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/auth/login_screen.dart';
import 'package:explore_indonesia/widgets/tombol_favorit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

/// Server palsu yang meniru AkunController + FavoritController Laravel.
class ServerPalsu {
  final akun = {'sarah.amanda@email.com': 1, 'ivana@email.com': 3};
  final favorit = <int, List<int>>{1: [2, 1], 3: []}; // id pengguna -> destinasi (terbaru dulu)
  final token = <String, int>{};
  final permintaan = <http.Request>[];
  bool mati = false;
  bool tolakToken = false;

  http.Response _json(Object isi, [int kode = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(isi)),
    kode,
    headers: {'content-type': 'application/json'},
  );

  late final klien = MockClient((r) async {
    if (mati) throw http.ClientException('server mati');
    permintaan.add(r);
    final jalur = r.url.path.replaceFirst('/api', '');
    if (r.method == 'POST' && jalur == '/akun/masuk') {
      final isi = jsonDecode(r.body) as Map;
      final id = akun[isi['identitas']]!;
      final t = 'token-$id-${token.length}';
      token[t] = id;
      return _json({'token': t, 'pengguna': {'id': id, 'nama': 'Pengguna $id', 'email': isi['identitas'], 'hp': '08120000000$id'}});
    }
    final id = token[(r.headers['Authorization'] ?? '').replaceFirst('Bearer ', '')];
    if (id == null || tolakToken) return _json({'message': 'Unauthenticated.'}, 401);
    if (r.method == 'POST' && jalur == '/akun/keluar') return _json({'pesan': 'ok'});
    final milik = favorit.putIfAbsent(id, () => []);
    if (r.method == 'GET' && jalur == '/akun/favorit') {
      return _json([for (final d in milik) {'id': d * 10, 'destinasi_id': d, 'dibuat': '2026-11-16T10:00:00Z'}]);
    }
    if (r.method == 'POST' && jalur == '/akun/favorit') {
      final d = (jsonDecode(r.body) as Map)['destinasi_id'] as int;
      if (milik.contains(d)) return _json({'destinasi_id': d});
      milik.insert(0, d);
      return _json({'destinasi_id': d}, 201);
    }
    final hapus = RegExp(r'^/akun/favorit/(\d+)$').firstMatch(jalur);
    if (r.method == 'DELETE' && hapus != null) {
      milik.remove(int.parse(hapus.group(1)!));
      return _json({'pesan': 'Dihapus dari favorit.'});
    }
    return _json({'message': 'Not Found'}, 404);
  });

  List<http.Request> get keFavorit =>
      permintaan.where((r) => r.url.path.contains('/akun/favorit')).toList();
}

void main() {
  final auth = AuthRepository.instance;
  final fav = FavoritRepository.instance;
  late ServerPalsu server;

  Future<void> masuk(String email) =>
      auth.masuk(identitas: email, kataSandi: 'jelajah123', ingatSaya: true);

  /// Tunggu permintaan di belakang layar selesai.
  Future<void> tunggu() => Future<void>.delayed(const Duration(milliseconds: 30));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    server = ServerPalsu();
    ApiClient.klien = server.klien;
    ApiClient.token = null;
    AuthRepository.pakaiApi = true;
    FavoritRepository.pakaiApi = true;
    await auth.keluar();
    auth.pesanSesiBerakhir = null;
    fav.muatUlang();
  });

  tearDown(() {
    // Kembali ke mode lokal untuk tes lain (lihat flutter_test_config.dart).
    AuthRepository.pakaiApi = false;
    FavoritRepository.pakaiApi = false;
    ApiClient.token = null;
    ApiClient.klien = http.Client();
    fav.muatUlang();
  });

  test('tombol hati membaca favorit dari server (dengan token)', () async {
    await masuk('sarah.amanda@email.com');
    expect(fav.apakahFavorit(1), isFalse); // belum datang, mulai mengambil
    await tunggu();
    expect(fav.apakahFavorit(1), isTrue);
    expect(fav.apakahFavorit(2), isTrue);
    expect(fav.apakahFavorit(3), isFalse);
    expect(fav.jumlah, 2);
    final r = server.keFavorit.single;
    expect(r.method, 'GET');
    expect(r.headers['Authorization'], 'Bearer ${ApiClient.token}');
  });

  test('tambah -> POST {destinasi_id}, hati langsung berubah, terbaru di atas', () async {
    await masuk('sarah.amanda@email.com');
    await fav.ambilDaftar();
    final proses = fav.ubah(3);
    expect(fav.apakahFavorit(3), isTrue); // langsung, tanpa menunggu server
    expect(await proses, isTrue);
    final r = server.keFavorit.last;
    expect(r.method, 'POST');
    expect(jsonDecode(r.body), {'destinasi_id': 3});
    expect(server.favorit[1], [3, 2, 1]);
    expect((await fav.ambilDaftar()).map((w) => w.id), [3, 2, 1]);
  });

  test('hapus -> DELETE /akun/favorit/{id}', () async {
    await masuk('sarah.amanda@email.com');
    await fav.ambilDaftar();
    expect(await fav.ubah(1), isFalse);
    expect(server.keFavorit.last.method, 'DELETE');
    expect(server.keFavorit.last.url.path, endsWith('/api/akun/favorit/1'));
    expect(server.favorit[1], [2]);
    expect(fav.jumlah, 1);
  });

  test('login dari komputer lain -> favorit yang sama', () async {
    await masuk('sarah.amanda@email.com');
    await fav.ambilDaftar();
    await fav.ubah(5);

    // "Komputer lain": penyimpanan browser kosong, memori kosong.
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    ApiClient.token = null;
    auth.pulihkanSesi(); // tidak ada sesi tersimpan
    fav.muatUlang();
    expect(auth.sudahMasuk, isFalse);
    await masuk('sarah.amanda@email.com');
    expect((await fav.ambilDaftar()).map((w) => w.id), [5, 2, 1]);
  });

  test('ganti akun -> favorit akun sebelumnya tidak terbawa', () async {
    await masuk('sarah.amanda@email.com');
    await fav.ambilDaftar();
    expect(fav.jumlah, 2);
    await auth.keluar();
    expect(fav.apakahFavorit(1), isFalse);
    expect(fav.jumlah, 0);
    await masuk('ivana@email.com');
    fav.apakahFavorit(1);
    await tunggu();
    expect(fav.apakahFavorit(1), isFalse);
    expect(await fav.ambilDaftar(), isEmpty);
  });

  test('menekan hati berkali-kali cepat -> dikirim berurutan, hasil akhir benar', () async {
    await masuk('sarah.amanda@email.com');
    await fav.ambilDaftar();
    final semua = [fav.ubah(4), fav.ubah(4), fav.ubah(4)];
    expect(await Future.wait(semua), [true, false, true]);
    expect(server.keFavorit.skip(1).map((r) => r.method), ['POST', 'DELETE', 'POST']);
    expect(server.favorit[1], contains(4));
    expect(fav.apakahFavorit(4), isTrue);
  });

  test('server mati saat menambah -> hati kembali seperti semula + pesan', () async {
    await masuk('sarah.amanda@email.com');
    await fav.ambilDaftar();
    server.mati = true;
    await expectLater(
      fav.ubah(3),
      throwsA(isA<AuthException>().having((e) => e.pesan, 'pesan', contains('Tidak bisa terhubung'))),
    );
    expect(fav.apakahFavorit(3), isFalse);
    expect(auth.sudahMasuk, isTrue);
  });

  test('server mati saat membuka layar Favorit -> ApiException (layar menampilkan Coba Lagi)', () async {
    await masuk('sarah.amanda@email.com');
    server.mati = true;
    await expectLater(fav.ambilDaftar(), throwsA(isA<ApiException>()));
  });

  test('token ditolak server -> dikeluarkan dari aplikasi', () async {
    await masuk('sarah.amanda@email.com');
    await fav.ambilDaftar();
    server.tolakToken = true;
    await expectLater(fav.ubah(3), throwsA(isA<AuthException>()));
    expect(auth.sudahMasuk, isFalse);
    expect(auth.pesanSesiBerakhir, isNotNull);
  });

  test('belum masuk -> AuthException perluMasuk, tidak menghubungi server', () async {
    await expectLater(
      fav.ubah(1),
      throwsA(isA<AuthException>().having((e) => e.perluMasuk, 'perluMasuk', isTrue)),
    );
    expect(server.permintaan, isEmpty);
    expect(await fav.ambilDaftar(), isEmpty);
  });

  testWidgets('belum masuk + tekan hati di Detail -> halaman Login terbuka', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(aplikasiDenganTumpukan([(Rute.detail, 1)]));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.tap(find.byType(TombolFavorit).first);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(server.permintaan, isEmpty);
  });
}
