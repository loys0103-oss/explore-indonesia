// Tes Langkah 2–4: Detail (ulasan, aktivitas, kuliner), Metode Pembayaran,
// dan Notifikasi membaca dari API Laravel.
// Memakai pengirim palsu (MockClient), jadi TIDAK butuh server menyala.
import 'dart:convert';

import 'package:explore_indonesia/data/api_client.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/notifikasi_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/sumber_metode_pembayaran.dart';
import 'package:explore_indonesia/data/sumber_wisata.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/metode_pembayaran.dart';
import 'package:explore_indonesia/models/notifikasi.dart';
import 'package:explore_indonesia/utils/teks_notifikasi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Isi "server" palsu, bisa diubah di tiap tes. Kunci = jalur API.
late Map<String, Object> isiServer;
late List<String> jalurDiminta;

void pasangServerPalsu() {
  jalurDiminta = [];
  ApiClient.klien = MockClient((permintaan) async {
    final jalur = permintaan.url.toString().replaceFirst(
      ApiClient.alamatDasar,
      '',
    );
    jalurDiminta.add(jalur);
    final isi = isiServer[jalur];
    if (isi == null) return http.Response('{"message":"Not Found"}', 404);
    if (isi is int) return http.Response('{"message":"Server Error"}', isi);
    return http.Response.bytes(utf8.encode(jsonEncode(isi)), 200);
  });
}

void main() {
  final auth = AuthRepository.instance;
  final notif = NotifikasiRepository.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    notif.bersihkan();
    isiServer = {
      '/destinasi': [
        {'id': 2, 'nama': 'TN Bromo Tengger Semeru', 'provinsi': 'Jawa Timur', 'kategori': 'Alam', 'subkategori': 'Gunung', 'harga': 350000, 'rating': 4.7, 'status': 'Aktif', 'populer': true, 'deskripsi': 'x', 'alamat': 'x', 'foto': 'bromo.jpg', 'jumlahUlasan': 1},
        {'id': 10, 'nama': 'Pantai Sangihe', 'provinsi': 'Sulawesi Utara', 'kategori': 'Alam', 'harga': 50000, 'rating': 4.5, 'status': 'Aktif', 'populer': false, 'deskripsi': 'x', 'alamat': 'x', 'jumlahUlasan': 0},
      ],
      '/destinasi/2/pelengkap': {
        'ulasan': [
          {'id': 9, 'nama': 'Budi', 'destinasi': 'TN Bromo Tengger Semeru', 'rating': 4, 'komentar': 'Dingin tapi indah', 'tanggal': '2025-08-01', 'status': 'Tampil'},
        ],
        'aktivitas': [
          {'id': 5, 'nama': 'Sunrise Jeep Tour Bromo', 'destinasi': 'TN Bromo Tengger Semeru', 'harga': 750000, 'kuota': 30, 'status': 'Aktif', 'deskripsi': 'Jeep ke Penanjakan'},
          {'id': 11, 'nama': 'Jalan Kaki Kawah', 'destinasi': 'TN Bromo Tengger Semeru', 'harga': 0, 'kuota': 0, 'status': 'Aktif', 'deskripsi': null},
        ],
        'kuliner': [
          {'id': 1, 'nama': 'Warung Tengger Asli', 'destinasi': 'TN Bromo Tengger Semeru', 'jenis': 'Masakan Tradisional', 'hargaRata': 35000, 'jamBuka': '06.00 - 20.00', 'rating': 4.6, 'status': 'Aktif'},
        ],
      },
      '/destinasi/10/pelengkap': {'ulasan': [], 'aktivitas': [], 'kuliner': []},
      '/pembayaran': [
        {'id': 1, 'nama': 'BCA Virtual Account', 'jenis': 'Virtual Account', 'biaya': 4000, 'aktif': true},
        {'id': 3, 'nama': 'BNI Virtual Account', 'jenis': 'Virtual Account', 'biaya': 4000, 'aktif': false},
        {'id': 4, 'nama': 'BRI Virtual Account (BRIVA)', 'jenis': 'Virtual Account', 'biaya': 4000, 'aktif': true},
        {'id': 5, 'nama': 'QRIS', 'jenis': 'QR Code', 'biaya': 0, 'aktif': true},
        {'id': 7, 'nama': 'ShopeePay & OVO', 'jenis': 'E-Wallet', 'biaya': 1500, 'aktif': true},
        {'id': 8, 'nama': 'Kartu Kredit Visa', 'jenis': 'Kartu Kredit', 'biaya': 2500, 'aktif': true},
        {'id': 9, 'nama': 'Bank Jago Virtual Account', 'jenis': 'Virtual Account', 'biaya': 0, 'aktif': true},
      ],
      '/notifikasi': [
        {'id': 1, 'judul': 'Pesanan dikonfirmasi', 'pesan': 'Untuk Sarah saja', 'tujuan': 'Pengguna tertentu', 'tanggal': '2025-07-03'},
        {'id': 2, 'judul': 'Promo Phinisi & Diving', 'pesan': 'Pakai kode NUSANTARA30', 'tujuan': 'Semua pengguna', 'tanggal': '2025-07-01'},
      ],
    };
    pasangServerPalsu();
    WisataRepository.sumber = SumberWisataApi();
    PemesananRepository.sumberMetode = SumberMetodeApi();
    NotifikasiRepository.ambilPengumuman =
        NotifikasiRepository.ambilPengumumanDariApi;
  });

  tearDown(() {
    // Kembalikan seperti flutter_test_config.dart untuk tes lain.
    WisataRepository.sumber = SumberWisataLokal();
    PemesananRepository.sumberMetode = SumberMetodeLokal();
    NotifikasiRepository.ambilPengumuman = null;
    ApiClient.klien = http.Client();
  });

  // ================================================== Langkah 2: Detail
  group('Langkah 2: Detail Wisata', () {
    test('ulasan, aktivitas, kuliner diambil dari /destinasi/{id}/pelengkap', () async {
      final d = (await WisataRepository().ambilDetailLengkap(2))!;
      expect(jalurDiminta, contains('/destinasi/2/pelengkap'));

      final u = d.ulasan.single;
      expect(u.namaPengguna, 'Budi');
      expect(u.rating, 4);
      expect(u.komentar, 'Dingin tapi indah');
      expect(u.tanggal, DateTime(2025, 8, 1));
      expect(d.wisata.jumlahUlasan, 1); // dari server, sama dengan daftar ulasan

      final jeep = d.aktivitas.first;
      expect(jeep.nama, 'Sunrise Jeep Tour Bromo');
      expect(jeep.harga, 750000);
      expect(jeep.kuota, 30);
      // Tabel aktivitas belum punya foto -> foto destinasinya.
      expect(jeep.foto, 'assets/images/contoh/bromo.jpg');
      expect(d.aktivitas.last.harga, 0); // "Gratis"
      expect(d.aktivitas.last.deskripsi, ''); // null dari server -> kosong

      final warung = d.kuliner.single;
      expect(warung.nama, 'Warung Tengger Asli');
      expect(warung.label, ['Masakan Tradisional']); // jenis -> label
      expect(warung.hargaMin, 35000); // harga rata-rata -> satu harga
      expect(warung.hargaMaks, 35000);
      expect(warung.jamBuka, '06.00 - 20.00');
      expect(warung.jarakKm, 0); // KartuKuliner menyembunyikan jarak
      expect(warung.menuRekomendasi, isEmpty);
    });

    test('tiket & galeri tetap dari data contoh (belum ada tabelnya)', () async {
      final d = (await WisataRepository().ambilDetailLengkap(2))!;
      expect(d.tiket, isNotEmpty);
      expect(d.galeri, isNotEmpty);
    });

    test('destinasi tanpa ulasan/aktivitas/kuliner -> daftar kosong', () async {
      final d = (await WisataRepository().ambilDetailLengkap(10))!;
      expect(d.ulasan, isEmpty);
      expect(d.aktivitas, isEmpty);
      expect(d.kuliner, isEmpty);
    });

    test('pelengkap SELALU diambil baru (perubahan admin langsung terlihat)', () async {
      await WisataRepository().ambilDetailLengkap(2);
      // Admin menyembunyikan satu-satunya ulasan.
      ((isiServer['/destinasi/2/pelengkap']! as Map)['ulasan'] as List).clear();
      final d = (await WisataRepository().ambilDetailLengkap(2))!;
      expect(d.ulasan, isEmpty);
      expect(jalurDiminta.where((j) => j == '/destinasi/2/pelengkap'), hasLength(2));
    });

    test('pelengkap gagal -> Detail mendapat ApiException (tombol Coba Lagi)', () async {
      isiServer['/destinasi/2/pelengkap'] = 500;
      await expectLater(
        WisataRepository().ambilDetailLengkap(2),
        throwsA(isA<ApiException>()),
      );
    });
  });

  // ======================================== Langkah 3: Metode Pembayaran
  group('Langkah 3: Metode Pembayaran', () {
    final repo = PemesananRepository.instance;

    test('hanya yang aktif & jenisnya didukung aplikasi', () async {
      final daftar = await repo.ambilMetodePembayaran();
      expect(daftar.map((m) => m.nama), [
        'BCA Virtual Account',
        'BRI Virtual Account (BRIVA)',
        'QRIS',
        'ShopeePay & OVO',
        'Bank Jago Virtual Account',
      ]);
      // BNI (saklar mati) & Kartu Kredit (belum ada layarnya) tidak tampil.
    });

    test('nama yang cocok dengan data contoh memakai kode & awalan VA-nya', () async {
      final daftar = await repo.ambilMetodePembayaran();
      final bca = daftar.firstWhere((m) => m.nama.startsWith('BCA'));
      expect(bca.kode, 'bca_va');
      expect(bca.prefiksVa, '8077');
      expect(bca.kelompok, KelompokMetode.virtualAccount);
      final bri = daftar.firstWhere((m) => m.nama.startsWith('BRI'));
      expect(bri.kode, 'bri_va'); // "(BRIVA)" tetap dikenali
      expect(daftar.firstWhere((m) => m.nama == 'QRIS').kelompok, KelompokMetode.instan);
    });

    test('metode baru dari admin diberi kode, singkatan & awalan VA otomatis', () async {
      final daftar = await repo.ambilMetodePembayaran();
      final shopee = daftar.firstWhere((m) => m.nama == 'ShopeePay & OVO');
      expect(shopee.kode, 'metode_7');
      expect(shopee.singkatan, 'ShopeePay');
      expect(shopee.kelompok, KelompokMetode.eWallet);
      expect(shopee.prefiksVa, isNull);
      final jago = daftar.firstWhere((m) => m.nama.startsWith('Bank Jago'));
      expect(jago.kode, 'metode_9');
      expect(jago.prefiksVa, '8009');
    });

    test('metodeDariKode mengenali metode dari server DAN pesanan lama', () async {
      await repo.ambilMetodePembayaran();
      expect(repo.metodeDariKode('metode_7')?.nama, 'ShopeePay & OVO');
      // "Bayar di Lokasi" sudah tidak ada di admin, tapi pesanan lama yang
      // memakainya tetap bisa ditampilkan.
      expect(repo.metodeDariKode('bayar_di_lokasi')?.diLokasi, isTrue);
    });

    test('saklar di admin langsung berpengaruh (selalu diambil baru)', () async {
      await repo.ambilMetodePembayaran();
      for (final m in isiServer['/pembayaran']! as List) {
        (m as Map)['aktif'] = false;
      }
      expect(await repo.ambilMetodePembayaran(), isEmpty);
    });

    test('server mati -> ApiException (tombol Coba Lagi)', () async {
      isiServer.remove('/pembayaran');
      await expectLater(
        repo.ambilMetodePembayaran(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  // ============================================== Langkah 4: Notifikasi
  group('Langkah 4: Notifikasi', () {
    setUp(
      () => auth.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      ),
    );

    List<Notifikasi> pengumuman() => notif
        .milikSaya()
        .where((n) => n.sumber == SumberNotifikasi.server)
        .toList();

    test('hanya pengumuman "Semua pengguna" yang tampil, digabung dengan notifikasi lokal', () async {
      await notif.muatPengumuman(paksa: true);
      final p = pengumuman().single;
      expect(teksNotifikasi(p).judul, 'Promo Phinisi & Diving');
      expect(teksNotifikasi(p).isi, 'Pakai kode NUSANTARA30');
      expect(p.waktu, DateTime(2025, 7, 1));
      expect(p.id, -2); // id negatif = dari server
      // Notifikasi lokal (pesan sambutan) tetap ada.
      expect(notif.milikSaya().any((n) => n.sumber == SumberNotifikasi.lokal), isTrue);
    });

    test('tanda "sudah dibaca" disimpan per akun & tetap ada setelah refresh', () async {
      await notif.muatPengumuman(paksa: true);
      final sebelum = notif.jumlahBelumDibaca;
      notif.tandaiDibaca(-2);
      expect(pengumuman().single.sudahDibaca, isTrue);
      expect(notif.jumlahBelumDibaca, sebelum - 1);

      notif.muatUlang(); // meniru halaman di-refresh
      expect(pengumuman().single.sudahDibaca, isTrue);
    });

    test('"Tandai Semua Dibaca" ikut menandai pengumuman', () async {
      await notif.muatPengumuman(paksa: true);
      // Seperti di aplikasi: daftar tampil dulu, baru tombolnya ditekan.
      expect(notif.jumlahBelumDibaca, greaterThanOrEqualTo(2));
      notif.tandaiSemuaDibaca();
      expect(notif.jumlahBelumDibaca, 0);
    });

    test('pengumuman yang dihapus admin ikut hilang setelah dimuat ulang', () async {
      await notif.muatPengumuman(paksa: true);
      expect(pengumuman(), hasLength(1));
      isiServer['/notifikasi'] = <Object>[];
      await notif.muatPengumuman(paksa: true);
      expect(pengumuman(), isEmpty);
    });

    test('hasil diingat 30 detik kecuali dipaksa', () async {
      await notif.muatPengumuman(paksa: true);
      await notif.muatPengumuman();
      expect(jalurDiminta.where((j) => j == '/notifikasi'), hasLength(1));
      await notif.muatPengumuman(paksa: true);
      expect(jalurDiminta.where((j) => j == '/notifikasi'), hasLength(2));
    });

    test('server mati -> notifikasi lokal tetap tampil + pesan gagal', () async {
      isiServer['/notifikasi'] = 500;
      await notif.muatPengumuman(paksa: true);
      expect(notif.galatPengumuman, isNotNull);
      expect(notif.milikSaya(), isNotEmpty); // sambutan lokal
      expect(pengumuman(), isEmpty);
    });
  });
}
