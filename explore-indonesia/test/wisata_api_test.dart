// Tes Langkah 1: WisataRepository membaca destinasi dari API Laravel.
// Memakai pengirim palsu (MockClient), jadi TIDAK butuh server menyala.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/favorit_repository.dart';
import 'package:explore_indonesia/data/sumber_wisata.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/filter_wisata.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Bentuk baris persis seperti jawaban GET /api/destinasi.
Map<String, dynamic> barisDestinasi({
  required int id,
  required String nama,
  String kategori = 'Alam',
  String? subkategori,
  String status = 'Aktif',
  String? foto,
  double? latitude,
  double? longitude,
  List<String>? label,
  int harga = 100000,
  double rating = 4.5,
  bool populer = false,
  int jumlahUlasan = 0,
}) => {
  'jumlahUlasan': jumlahUlasan, // dihitung server dari tabel ulasan
  'id': id,
  'nama': nama,
  'provinsi': 'Provinsi $id',
  'kategori': kategori,
  'harga': harga,
  'rating': rating,
  'status': status,
  'populer': populer,
  'deskripsi': 'Deskripsi $nama',
  'alamat': 'Alamat $nama',
  'ringkasan': 'Ringkasan $nama',
  'jamBuka': '08.00 - 17.00 WIB',
  'latitude': latitude,
  'longitude': longitude,
  'label': label,
  'subkategori': subkategori,
  'foto': foto,
};

void main() {
  late List<Map<String, dynamic>> isiServer;
  late int jumlahPermintaan;

  setUp(() {
    jumlahPermintaan = 0;
    isiServer = [
      barisDestinasi(
        id: 1,
        nama: 'Kepulauan Raja Ampat',
        kategori: 'Pantai',
        foto: 'raja_ampat.jpg',
        latitude: -0.2346,
        longitude: 130.5079,
        label: ['Bahari', 'UNESCO'],
        harga: 1125000,
        rating: 4.8,
        populer: true,
        jumlahUlasan: 1,
      ),
      barisDestinasi(
        id: 2,
        nama: 'TN Bromo Tengger Semeru',
        subkategori: 'Gunung',
        foto: 'bromo.jpg',
        label: ['Gunung'],
        rating: 4.7,
      ),
      barisDestinasi(id: 7, nama: 'Taman Laut Bunaken', status: 'Draf'),
      barisDestinasi(id: 10, nama: 'Pantai Sangihe'),
    ];
    ApiClient.klien = MockClient((permintaan) async {
      expect(permintaan.headers['Accept'], 'application/json');
      final jalur = permintaan.url.toString().replaceFirst(
        ApiClient.alamatDasar,
        '',
      );
      final Object isi;
      if (jalur == '/destinasi') {
        jumlahPermintaan++;
        isi = isiServer;
      } else if (jalur == '/destinasi/1/pelengkap') {
        isi = {
          'ulasan': [
            {'id': 2, 'nama': 'Sarah Amanda', 'destinasi': 'Kepulauan Raja Ampat', 'rating': 5, 'komentar': 'Jernih!', 'tanggal': '2025-07-22', 'status': 'Tampil'},
          ],
          'aktivitas': <Object>[],
          'kuliner': <Object>[],
        };
      } else if (RegExp(r'^/destinasi/\d+/pelengkap$').hasMatch(jalur)) {
        isi = {'ulasan': <Object>[], 'aktivitas': <Object>[], 'kuliner': <Object>[]};
      } else {
        return http.Response('{"message":"Not Found"}', 404);
      }
      return http.Response.bytes(
        utf8.encode(jsonEncode(isi)),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    WisataRepository.sumber = SumberWisataApi();
  });

  tearDown(() {
    // Kembalikan ke data contoh untuk tes lain (lihat flutter_test_config.dart).
    WisataRepository.sumber = SumberWisataLokal();
    ApiClient.klien = http.Client();
  });

  test('kolom destinasi Laravel diterjemahkan ke model Wisata', () async {
    final w = (await WisataRepository().ambilDetail(1))!;
    expect(w.nama, 'Kepulauan Raja Ampat');
    expect(w.lokasi, 'Provinsi 1'); // provinsi -> lokasi
    expect(w.kategoriId, 2); // 'Pantai' -> 2
    expect(w.hargaMulai, 1125000); // harga -> hargaMulai
    expect(w.jamOperasional, '08.00 - 17.00 WIB'); // jamBuka -> jamOperasional
    expect(w.fotoUtama, 'assets/images/contoh/raja_ampat.jpg');
    expect(w.label, ['Bahari', 'UNESCO']);
    expect(w.latitude, -0.2346);
    expect(w.punyaKoordinat, isTrue);
    expect(w.populer, isTrue);

    final bromo = (await WisataRepository().ambilDetail(2))!;
    expect(bromo.subkategoriId, 11); // 'Gunung' -> 11
  });

  test('hanya destinasi Aktif yang tampil di aplikasi', () async {
    final semua = await WisataRepository().ambilSemua();
    expect(semua.map((w) => w.nama), isNot(contains('Taman Laut Bunaken')));
    expect(semua, hasLength(3));
    expect(await WisataRepository().ambilDetail(7), isNull);
  });

  test('destinasi baru dari admin tetap tampil walau tanpa foto & koordinat', () async {
    final w = (await WisataRepository().ambilDetail(10))!;
    expect(w.nama, 'Pantai Sangihe');
    expect(w.fotoUtama, ''); // GambarWisata menampilkan kotak cadangan
    expect(w.punyaKoordinat, isFalse); // PetaLokasi memakai alamat
    expect(w.label, isEmpty);
  });

  test('Beranda yang meminta banyak hal cukup SEKALI menghubungi server', () async {
    final repo = WisataRepository();
    await Future.wait([
      repo.ambilSorotan(),
      repo.ambilPopuler(),
      repo.ambilTerbaru(),
      repo.cari(),
      repo.ambilDaftarLokasi(),
    ]);
    expect(jumlahPermintaan, 1);

    WisataRepository.muatUlang(); // tombol "Coba Lagi"
    await repo.ambilSemua();
    expect(jumlahPermintaan, 2);
  });

  test('pencarian & saringan tetap bekerja dengan data dari API', () async {
    final repo = WisataRepository();
    expect(
      (await repo.cari(const FilterWisata(kataKunci: 'bromo'))).single.id,
      2,
    );
    expect(
      (await repo.cari(const FilterWisata(kategoriId: 2))).single.nama,
      'Kepulauan Raja Ampat',
    );
    // "beach" = sinonim Pantai (istilah_pencarian.dart)
    expect(
      (await repo.cari(const FilterWisata(kataKunci: 'beach'))).single.id,
      1,
    );
    expect(
      (await repo.cari(
        const FilterWisata(urutan: UrutanWisata.hargaTertinggi),
      )).first.id,
      1,
    );
  });

  test('"Wisata Terbaru" memakai urutan id (id besar = lebih baru)', () async {
    final terbaru = await WisataRepository().ambilTerbaru(jumlah: 1);
    expect(terbaru.single.id, 10);
  });

  test('detail: ulasan dari API, tiket & galeri dari data contoh yang NAMANYA cocok', () async {
    // "Kepulauan Raja Ampat" (Supabase) = "Raja Ampat" (data contoh).
    final d = (await WisataRepository().ambilDetailLengkap(1))!;
    expect(d.tiket, isNotEmpty);
    expect(d.galeri, isNotEmpty);
    expect(d.wisata.jumlahUlasan, 1); // dihitung server, bukan data contoh
    expect(d.ulasan.single.namaPengguna, 'Sarah Amanda');

    // Destinasi yang tidak ada di data contoh -> tiket/galeri kosong.
    final sangihe = (await WisataRepository().ambilDetailLengkap(10))!;
    expect(sangihe.tiket, isEmpty);
    expect(sangihe.ulasan, isEmpty);
    expect(sangihe.wisata.jumlahUlasan, 0);
    expect(sangihe.hargaDewasa, 100000); // tanpa tiket -> harga mulai
  });

  test('cocokkanWisataLokal mencocokkan nama tanpa peduli huruf besar/kecil', () {
    expect(cocokkanWisataLokal('Kepulauan Raja Ampat')?.nama, 'Raja Ampat');
    expect(cocokkanWisataLokal('candi borobudur')?.id, 3);
    expect(cocokkanWisataLokal('Pantai Sangihe'), isNull);
  });

  test('server mati -> ApiException dengan pesan yang jelas', () async {
    ApiClient.klien = MockClient((_) async => throw http.ClientException('mati'));
    WisataRepository.sumber = SumberWisataApi();
    await expectLater(
      WisataRepository().ambilSemua(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.pesan,
          'pesan',
          contains('Tidak bisa terhubung ke server'),
        ),
      ),
    );
  });

  test('server error 500 -> ApiException berisi kode, dan tidak diingat', () async {
    var gagal = true;
    ApiClient.klien = MockClient((_) async {
      jumlahPermintaan++;
      return gagal
          ? http.Response('{"message":"Server Error"}', 500)
          : http.Response(jsonEncode(isiServer), 200);
    });
    WisataRepository.sumber = SumberWisataApi();
    await expectLater(
      WisataRepository().ambilSemua(),
      throwsA(isA<ApiException>().having((e) => e.kodeStatus, 'kode', 500)),
    );
    // Percobaan berikutnya langsung menghubungi server lagi (tidak memakai
    // hasil gagal yang diingat).
    gagal = false;
    expect(await WisataRepository().ambilSemua(), hasLength(3));
  });

  test('favorit membaca wisata dari sumber yang sama (API)', () async {
    // Tanpa login, daftar favorit kosong & tidak error.
    expect(await FavoritRepository.instance.ambilDaftar(), isEmpty);
  });
}
