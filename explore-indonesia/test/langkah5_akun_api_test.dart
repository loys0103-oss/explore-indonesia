// Tes Langkah 5: akun wisatawan lewat API Laravel (daftar, masuk, profil,
// keluar, token tersimpan). Memakai "server palsu" (MockClient), jadi
// TIDAK butuh server menyala.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server palsu yang meniru AkunController Laravel.
class ServerPalsu {
  final pengguna = <Map<String, dynamic>>[
    {'id': 1, 'nama': 'Sarah Amanda', 'email': 'sarah.amanda@email.com', 'hp': '+62 812-3456-7890', 'bergabung': '2025-03-14', 'status': 'Aktif'},
    {'id': 5, 'nama': 'Kevin Pangemanan', 'email': 'kevin.p@email.com', 'hp': '+62 852-4444-5555', 'bergabung': '2025-06-15', 'status': 'Diblokir'},
  ];
  final sandi = <int, String>{1: 'jelajah123', 5: 'jelajah123'};
  final token = <String, int>{}; // token -> id pengguna
  final permintaan = <http.Request>[];
  bool mati = false;
  bool terlaluBanyak = false;

  http.Response _json(Object isi, [int kode = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(isi)),
    kode,
    headers: {'content-type': 'application/json'},
  );

  http.Response _galat(String kolom, String pesan) =>
      _json({'message': pesan, 'errors': {kolom: [pesan]}}, 422);

  late final klien = MockClient((r) async {
    if (mati) throw http.ClientException('server mati');
    permintaan.add(r);
    final jalur = r.url.path.replaceFirst('/api', '');
    final isi = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
    final auth = r.headers['Authorization'];
    final idDariToken = auth == null ? null : token[auth.replaceFirst('Bearer ', '')];

    if (terlaluBanyak) return _json({'message': 'Too Many Attempts.'}, 429);

    switch ('${r.method} $jalur') {
      case 'POST /akun/masuk':
        final p = pengguna.where((u) => u['email'] == '${isi['identitas']}'.toLowerCase()).firstOrNull;
        if (p == null || sandi[p['id']] != isi['password']) {
          return _galat('identitas', 'Email/nomor telepon atau kata sandi salah. Silakan periksa kembali.');
        }
        if (p['status'] == 'Diblokir') {
          return _json({'message': 'Akunmu sedang diblokir oleh admin.'}, 403);
        }
        final t = '${token.length + 1}|token-${p['id']}';
        token[t] = p['id'] as int;
        return _json({'token': t, 'pengguna': p});
      case 'POST /akun/daftar':
        if (pengguna.any((u) => u['email'] == isi['email'])) {
          return _galat('email', 'Email ini sudah terdaftar. Silakan masuk.');
        }
        final baru = {'id': 9, 'nama': isi['nama'], 'email': isi['email'], 'hp': isi['hp'], 'bergabung': '2026-11-16', 'status': 'Aktif'};
        pengguna.add(baru);
        sandi[9] = isi['password'] as String;
        return _json({'pesan': 'Akun berhasil dibuat.', 'pengguna': baru}, 201);
    }
    // Alamat di bawah ini butuh token.
    if (idDariToken == null) return _json({'message': 'Unauthenticated.'}, 401);
    final saya = pengguna.firstWhere((u) => u['id'] == idDariToken);
    switch ('${r.method} $jalur') {
      case 'GET /akun/profil':
        return _json(saya);
      case 'PUT /akun/profil':
        saya.addAll({'nama': isi['nama'], 'hp': isi['hp']});
        return _json(saya);
      case 'POST /akun/keluar':
        token.remove(auth!.replaceFirst('Bearer ', ''));
        return _json({'pesan': 'Berhasil keluar.'});
    }
    return _json({'message': 'Not Found'}, 404);
  });

  /// Admin memblokir pengguna -> semua tokennya dihapus.
  void blokir(int id) {
    pengguna.firstWhere((u) => u['id'] == id)['status'] = 'Diblokir';
    token.removeWhere((_, v) => v == id);
  }
}

void main() {
  final auth = AuthRepository.instance;
  late ServerPalsu server;

  /// Meniru aplikasi ditutup lalu dibuka lagi (memori kosong, Splash
  /// memulihkan sesi dari penyimpanan browser).
  Future<void> bukaUlangAplikasi() async {
    ApiClient.token = null;
    auth.pulihkanSesi();
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    server = ServerPalsu();
    ApiClient.klien = server.klien;
    ApiClient.token = null;
    AuthRepository.pakaiApi = true;
    await auth.keluar();
    auth.pesanSesiBerakhir = null;
  });

  tearDown(() {
    // Kembali ke akun lokal untuk tes lain (lihat flutter_test_config.dart).
    AuthRepository.pakaiApi = false;
    ApiClient.token = null;
    ApiClient.klien = http.Client();
  });

  group('Masuk', () {
    test('mengirim identitas & password, lalu memakai data dari server', () async {
      final p = await auth.masuk(identitas: ' Sarah.Amanda@email.com ', kataSandi: 'jelajah123', ingatSaya: false);
      final r = server.permintaan.single;
      expect(r.method, 'POST');
      expect(r.url.path, endsWith('/api/akun/masuk'));
      expect(r.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(r.body), {'identitas': 'Sarah.Amanda@email.com', 'password': 'jelajah123'});
      expect(p.id, 1);
      expect(p.telepon, '+62 812-3456-7890'); // kolom "hp" di Laravel
      expect(auth.sudahMasuk, isTrue);
      expect(ApiClient.token, isNotNull);
    });

    test('kata sandi salah -> pesan dari server', () async {
      await expectLater(
        auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'salah123', ingatSaya: false),
        throwsA(isA<AuthException>().having((e) => e.pesan, 'pesan', contains('kata sandi salah'))),
      );
      expect(auth.sudahMasuk, isFalse);
    });

    test('akun Diblokir tidak bisa masuk', () async {
      await expectLater(
        auth.masuk(identitas: 'kevin.p@email.com', kataSandi: 'jelajah123', ingatSaya: true),
        throwsA(isA<AuthException>().having((e) => e.pesan, 'pesan', contains('diblokir'))),
      );
      expect(auth.sudahMasuk, isFalse);
      expect(PenyimpananLokal.ambilToken(), isNull);
    });

    test('server mati -> pesan "Tidak bisa terhubung"', () async {
      server.mati = true;
      await expectLater(
        auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: false),
        throwsA(isA<AuthException>().having((e) => e.pesan, 'pesan', contains('Tidak bisa terhubung'))),
      );
    });

    test('terlalu banyak percobaan (429) -> diminta menunggu', () async {
      server.terlaluBanyak = true;
      await expectLater(
        auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'x', ingatSaya: false),
        throwsA(isA<AuthException>().having((e) => e.pesan, 'pesan', contains('Tunggu 1 menit'))),
      );
    });
  });

  group('Token tersimpan (tetap masuk setelah aplikasi dibuka ulang)', () {
    test('"Ingat saya" -> tetap masuk, token ikut dikirim ke server', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: true);
      final token = ApiClient.token;
      expect(PenyimpananLokal.ambilToken(), token);

      // Admin mengganti nama Sarah selagi aplikasi tertutup.
      server.pengguna.first['nama'] = 'Sarah A.';
      await bukaUlangAplikasi();

      expect(auth.sudahMasuk, isTrue);
      expect(ApiClient.token, token);
      final cek = server.permintaan.last;
      expect(cek.url.path, endsWith('/api/akun/profil'));
      expect(cek.headers['Authorization'], 'Bearer $token');
      expect(auth.penggunaAktif!.nama, 'Sarah A.'); // diperbarui dari server
    });

    test('tanpa "Ingat saya" -> harus masuk lagi setelah dibuka ulang', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: false);
      expect(PenyimpananLokal.ambilToken(), isNull);
      await bukaUlangAplikasi();
      expect(auth.sudahMasuk, isFalse);
    });

    test('akun diblokir admin -> saat dibuka ulang langsung dikeluarkan', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: true);
      server.blokir(1);
      await bukaUlangAplikasi();
      expect(auth.sudahMasuk, isFalse);
      expect(auth.pesanSesiBerakhir, contains('Sesi login sudah berakhir'));
      expect(PenyimpananLokal.ambilToken(), isNull);
      expect(ApiClient.token, isNull);
    });

    test('server mati saat dibuka ulang -> tetap masuk dengan data tersimpan', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: true);
      server.mati = true;
      await bukaUlangAplikasi();
      expect(auth.sudahMasuk, isTrue);
      expect(auth.penggunaAktif!.email, 'sarah.amanda@email.com');
      expect(auth.pesanSesiBerakhir, isNull);
    });

    test('sesi lama dari mode lokal (tanpa token) -> harus masuk ke server', () async {
      await PenyimpananLokal.simpanJson('sesi_pengguna', {'id': 1, 'nama': 'Sarah', 'email': 'sarah.amanda@email.com', 'telepon': '0812'});
      await bukaUlangAplikasi();
      expect(auth.sudahMasuk, isFalse);
    });
  });

  group('Daftar', () {
    test('mengirim nama, email, hp, password -> akun baru bisa masuk', () async {
      await auth.daftar(nama: ' Budi Baru ', email: 'budi.baru@email.com', telepon: '081299998888', kataSandi: 'rahasia123');
      expect(jsonDecode(server.permintaan.single.body), {
        'nama': 'Budi Baru',
        'email': 'budi.baru@email.com',
        'hp': '081299998888',
        'password': 'rahasia123',
      });
      expect(auth.sudahMasuk, isFalse); // setelah daftar diminta masuk
      final p = await auth.masuk(identitas: 'budi.baru@email.com', kataSandi: 'rahasia123', ingatSaya: false);
      expect(p.id, 9);
    });

    test('email sudah terdaftar -> pesan dari server', () async {
      await expectLater(
        auth.daftar(nama: 'Sarah Lagi', email: 'sarah.amanda@email.com', telepon: '081311112222', kataSandi: 'rahasia123'),
        throwsA(isA<AuthException>().having((e) => e.pesan, 'pesan', 'Email ini sudah terdaftar. Silakan masuk.')),
      );
    });
  });

  group('Edit Profil', () {
    test('PUT /akun/profil dengan token, data baru tersimpan', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: true);
      final p = await auth.perbaruiProfil(nama: 'Sarah Amanda Putri', telepon: '081234567891');
      final r = server.permintaan.last;
      expect(r.method, 'PUT');
      expect(r.headers['Authorization'], 'Bearer ${ApiClient.token}');
      expect(jsonDecode(r.body), {'nama': 'Sarah Amanda Putri', 'hp': '081234567891'});
      expect(p.nama, 'Sarah Amanda Putri');
      expect(server.pengguna.first['nama'], 'Sarah Amanda Putri');
      // Setelah dibuka ulang (server mati), nama baru tetap tampil.
      server.mati = true;
      await bukaUlangAplikasi();
      expect(auth.penggunaAktif!.nama, 'Sarah Amanda Putri');
    });

    test('token ditolak saat menyimpan -> pesan + dikeluarkan', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: true);
      server.blokir(1);
      await expectLater(
        auth.perbaruiProfil(nama: 'Sarah', telepon: '081234567890'),
        throwsA(isA<AuthException>()),
      );
      expect(auth.sudahMasuk, isFalse);
      expect(auth.pesanSesiBerakhir, isNotNull);
    });
  });

  group('Keluar', () {
    test('token dihapus di server DAN di browser', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: true);
      final token = ApiClient.token!;
      await auth.keluar();
      final r = server.permintaan.last;
      expect(r.url.path, endsWith('/api/akun/keluar'));
      expect(r.headers['Authorization'], 'Bearer $token');
      expect(server.token, isEmpty);
      expect(PenyimpananLokal.ambilToken(), isNull);
      expect(ApiClient.token, isNull);
      await bukaUlangAplikasi();
      expect(auth.sudahMasuk, isFalse);
    });

    test('server mati -> tetap bisa keluar dari aplikasi', () async {
      await auth.masuk(identitas: 'sarah.amanda@email.com', kataSandi: 'jelajah123', ingatSaya: true);
      server.mati = true;
      await auth.keluar();
      expect(auth.sudahMasuk, isFalse);
      expect(PenyimpananLokal.ambilToken(), isNull);
    });
  });

  test('ApiClient: error 422 menampilkan pesan isian pertama dari Laravel', () async {
    ApiClient.klien = MockClient((_) async => http.Response(
      jsonEncode({'message': 'Nama wajib diisi. (and 1 more error)', 'errors': {'nama': ['Nama wajib diisi.'], 'hp': ['HP wajib diisi.']}}),
      422,
    ));
    await expectLater(
      ApiClient.kirim('/akun/daftar', {}),
      throwsA(isA<ApiException>().having((e) => e.pesan, 'pesan', 'Nama wajib diisi.')),
    );
  });
}
