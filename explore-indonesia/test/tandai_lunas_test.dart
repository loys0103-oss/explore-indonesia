// Tes Rencana Liburan Bersama — "Tandai Lunas" (Flutter):
// membaca jawaban server dan mengirim permintaan yang benar.
// Memakai "server palsu" (MockClient), jadi TIDAK butuh server menyala.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/liburan_bersama_repository.dart';
import 'package:explore_indonesia/models/liburan_bersama.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Ringkasan biaya setelah "Ivana -> Sarah Rp300.000" ditandai lunas.
Map<String, dynamic> ringkasanLunas() => {
  'daftar': [
    {
      'id': 1, 'judul': 'Mobil', 'kategori': 'Transportasi', 'jumlah': 600000,
      'tanggal': null, 'pembayar': {'pengguna_id': 1, 'nama': 'Sarah'},
      'bisa_diubah': true,
    },
  ],
  'pembagian': {
    'total': 600000,
    'jumlah_anggota': 2,
    'per_orang': 300000,
    'orang': [
      {'pengguna_id': 1, 'nama': 'Sarah', 'masih_anggota': true, 'sudah_bayar': 600000, 'bagian': 300000, 'sudah_transfer': -300000, 'saldo': 0},
      {'pengguna_id': 3, 'nama': 'Ivana', 'masih_anggota': true, 'sudah_bayar': 0, 'bagian': 300000, 'sudah_transfer': 300000, 'saldo': 0},
    ],
    'penyelesaian': [],
    'semua_lunas': true,
  },
  'pelunasan': [
    {
      'id': 7,
      'dari': {'pengguna_id': 3, 'nama': 'Ivana'},
      'ke': {'pengguna_id': 1, 'nama': 'Sarah'},
      'jumlah': 300000,
      'dibuat': '2026-12-09T10:00:00+00:00',
      'bisa_dibatalkan': true,
    },
  ],
};

void main() {
  test('ringkasan biaya membaca daftar pelunasan & tanda semua lunas', () {
    final r = RingkasanBiayaBersama.dariJson(ringkasanLunas());

    expect(r.semuaLunas, isTrue);
    expect(r.penyelesaian, isEmpty);
    expect(r.pelunasan, hasLength(1));
    expect(r.pelunasan.first.dari, 'Ivana');
    expect(r.pelunasan.first.ke, 'Sarah');
    expect(r.pelunasan.first.jumlah, 300000);
    expect(r.pelunasan.first.bisaDibatalkan, isTrue);
    expect(r.pelunasan.first.dibuat, isNotNull);
    expect(r.orang.last.sudahTransfer, 300000);
  });

  test('jawaban server lama (tanpa pelunasan) tetap terbaca', () {
    final lama = ringkasanLunas()
      ..remove('pelunasan')
      ..['pembagian'].remove('semua_lunas');
    final r = RingkasanBiayaBersama.dariJson(lama);
    expect(r.pelunasan, isEmpty);
    expect(r.semuaLunas, isFalse);
  });

  test('tandai lunas & batalkan mengirim permintaan yang benar', () async {
    final permintaan = <http.Request>[];
    ApiClient.klien = MockClient((req) async {
      permintaan.add(req);
      return http.Response(
        jsonEncode(ringkasanLunas()),
        req.method == 'POST' ? 201 : 200,
        headers: {'content-type': 'application/json'},
      );
    });
    ApiClient.token = 'token-sarah';
    final repo = LiburanBersamaRepository.instance;

    final hasil = await repo.tandaiLunas(
      5,
      const Penyelesaian(dariId: 3, dari: 'Ivana', keId: 1, ke: 'Sarah', jumlah: 300000),
    );
    expect(hasil.semuaLunas, isTrue);
    expect(permintaan.last.method, 'POST');
    expect(permintaan.last.url.path, endsWith('/akun/rencana/5/pelunasan'));
    expect(jsonDecode(permintaan.last.body), {'dari_id': 3, 'ke_id': 1, 'jumlah': 300000});

    await repo.batalkanLunas(5, 7);
    expect(permintaan.last.method, 'DELETE');
    expect(permintaan.last.url.path, endsWith('/akun/rencana/5/pelunasan/7'));
  });
}
