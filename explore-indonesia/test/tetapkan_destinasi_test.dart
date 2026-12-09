// Tes Rencana Liburan Bersama — "Tetapkan Destinasi" (Flutter):
// membaca status terpilih/voting ditutup dan mengirim permintaan yang benar.
// Memakai "server palsu" (MockClient), jadi TIDAK butuh server menyala.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/liburan_bersama_repository.dart';
import 'package:explore_indonesia/models/liburan_bersama.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> usulan(int id, String nama, {bool terpilih = false, bool ditutup = false}) => {
  'id': id,
  'destinasi': {'id': id * 10, 'nama': nama, 'provinsi': 'Indonesia', 'kategori': 'Alam', 'harga': 100000, 'rating': 4.5, 'foto': ''},
  'pengusul': {'pengguna_id': 1, 'nama': 'Sarah'},
  'catatan': null,
  'jumlah_suara': 1,
  'saya_memilih': true,
  'pemilih': [{'pengguna_id': 1, 'nama': 'Sarah'}],
  'dibuat': '2026-12-09T10:00:00+00:00',
  'terpilih': terpilih,
  'voting_ditutup': ditutup,
};

void main() {
  test('usulan membaca status terpilih & voting ditutup', () {
    final u = UsulanDestinasi.dariJson(usulan(2, 'Bromo', terpilih: true, ditutup: true));
    expect(u.terpilih, isTrue);
    expect(u.votingDitutup, isTrue);

    // Jawaban server lama (tanpa kolom baru) tetap terbaca: voting dibuka.
    final lama = usulan(1, 'Raja Ampat')..remove('terpilih')..remove('voting_ditutup');
    final l = UsulanDestinasi.dariJson(lama);
    expect(l.terpilih, isFalse);
    expect(l.votingDitutup, isFalse);
  });

  test('rencana membaca nama destinasi terpilih', () {
    final r = Rencana.dariJson({
      'id': 5, 'nama': 'Liburan', 'kode_undangan': 'ABCD2345',
      'peran_saya': 'Pembuat', 'jumlah_anggota': 2, 'destinasi_terpilih': 'Bromo',
    });
    expect(r.destinasiTerpilih, 'Bromo');
  });

  test('tetapkan & buka voting lagi mengirim permintaan yang benar', () async {
    final permintaan = <http.Request>[];
    ApiClient.klien = MockClient((req) async {
      permintaan.add(req);
      final ditutup = req.method == 'POST';
      return http.Response(
        jsonEncode([
          usulan(2, 'Bromo', terpilih: ditutup, ditutup: ditutup),
          usulan(1, 'Raja Ampat', ditutup: ditutup),
        ]),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    ApiClient.token = 'token-sarah';
    final repo = LiburanBersamaRepository.instance;

    final hasil = await repo.tetapkanDestinasi(5, 2);
    expect(permintaan.last.method, 'POST');
    expect(permintaan.last.url.path, endsWith('/akun/rencana/5/usulan/2/tetapkan'));
    expect(hasil.first.terpilih, isTrue);
    expect(hasil.every((u) => u.votingDitutup), isTrue);

    final dibuka = await repo.bukaVotingLagi(5);
    expect(permintaan.last.method, 'DELETE');
    expect(permintaan.last.url.path, endsWith('/akun/rencana/5/tetapkan'));
    expect(dibuka.any((u) => u.terpilih), isFalse);
  });
}
