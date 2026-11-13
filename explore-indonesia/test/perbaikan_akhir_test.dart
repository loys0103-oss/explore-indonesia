// Tes FINAL FIX Tahap 5: posisi gulir, pencarian dua bahasa, notifikasi
// lama, akun lokal, kuliner, refund, dan data multibahasa.
import 'dart:async';
import 'dart:convert';

import 'package:explore_indonesia/data/akun_lokal.dart';
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/data_contoh.dart';
import 'package:explore_indonesia/data/favorit_repository.dart';
import 'package:explore_indonesia/data/kuliner_repository.dart';
import 'package:explore_indonesia/data/notifikasi_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/preferensi_repository.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/draf_pemesanan.dart';
import 'package:explore_indonesia/models/fasilitas.dart';
import 'package:explore_indonesia/models/filter_wisata.dart';
import 'package:explore_indonesia/models/makanan_khas.dart';
import 'package:explore_indonesia/models/notifikasi.dart';
import 'package:explore_indonesia/models/pemesanan.dart';
import 'package:explore_indonesia/models/pengajuan_refund.dart';
import 'package:explore_indonesia/models/preferensi.dart';
import 'package:explore_indonesia/models/tiket.dart';
import 'package:explore_indonesia/models/wisata.dart';
import 'package:explore_indonesia/rute.dart';
import 'package:explore_indonesia/screens/beranda/beranda_screen.dart';
import 'package:explore_indonesia/screens/detail/detail_wisata_screen.dart';
import 'package:explore_indonesia/screens/favorit/favorit_screen.dart';
import 'package:explore_indonesia/screens/jelajah/jelajah_screen.dart';
import 'package:explore_indonesia/utils/bahasa.dart';
import 'package:explore_indonesia/utils/teks_notifikasi.dart';
import 'package:explore_indonesia/widgets/navigasi_bawah.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bantu_tes.dart';

Future<void> _tunggu(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Finder _menuBawah(String label) =>
    find.descendant(of: find.byType(NavigasiBawah), matching: find.text(label));

/// Area gulir utama di dalam halaman [jenis] (Beranda/Jelajah/Favorit).
ScrollableState _gulir(WidgetTester tester, Type jenis) => tester.state(
  find
      .descendant(of: find.byType(jenis), matching: find.byType(Scrollable))
      .first,
);

void main() {
  final pref = PreferensiRepository.instance;

  setUpAll(() => initializeDateFormatting());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    PemesananRepository.instance.bersihkan();
    NotifikasiRepository.instance.bersihkan();
    pref.muatUlang();
    AuthRepository.instance.muatUlangAkun();
    FavoritRepository.instance.muatUlang();
  });

  Future<void> masuk(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.runAsync(
      () => AuthRepository.instance.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      ),
    );
  }

  // ------------------------------------------------------------- D: gulir
  testWidgets('D: ganti bahasa & mata uang tidak mengembalikan gulir ke atas '
      '(Beranda, Jelajah, Favorit)', (tester) async {
    await masuk(tester);
    await tester.pumpWidget(aplikasiDi(Rute.beranda));
    await _tunggu(tester);

    // Gulir ketiga tab ke bawah.
    final posisi = <Type, double>{};
    for (final (menu, jenis) in [
      ('Jelajah', JelajahScreen),
      ('Favorit', FavoritScreen),
      ('Beranda', BerandaScreen),
    ]) {
      await tester.tap(_menuBawah(menu));
      await _tunggu(tester);
      final s = _gulir(tester, jenis);
      s.position.jumpTo(s.position.maxScrollExtent.clamp(0, 400).toDouble());
      await tester.pump();
      posisi[jenis] = s.position.pixels;
    }
    expect(posisi[BerandaScreen], greaterThan(0));
    expect(posisi[JelajahScreen], greaterThan(0));

    // Ganti bahasa + mata uang.
    unawaited(pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.usd));
    await _tunggu(tester);
    expect(_menuBawah('Home'), findsOneWidget); // teks sudah English

    for (final (menu, jenis) in [
      ('Home', BerandaScreen),
      ('Explore', JelajahScreen),
      ('Favorites', FavoritScreen),
    ]) {
      await tester.tap(_menuBawah(menu));
      await _tunggu(tester);
      expect(
        _gulir(tester, jenis).position.pixels,
        posisi[jenis],
        reason: 'posisi gulir $jenis harus tetap',
      );
    }
    // Harga wisata ikut berubah ke USD tanpa membangun ulang halaman.
    expect(find.textContaining('US\$'), findsWidgets);
  });

  // ------------------------------------------------------- I: refund
  group('I: pengajuan refund untuk pesanan lunas yang dibatalkan', () {
    final repo = PemesananRepository.instance;

    Future<Pemesanan> pesan({required bool lunas}) async {
      final d = (await WisataRepository().ambilDetailLengkap(1))!;
      final dewasa = d.tiket.firstWhere((t) => t.jenis == 'Dewasa');
      final p = await repo.buatPemesanan(
        DrafPemesanan(
          wisata: d.wisata,
          tanggalKunjungan: DateTime.now().add(const Duration(days: 5)),
          jumlahPerTiket: {dewasa.id: 2},
          daftarTiket: d.tiket,
          namaPemesan: 'Sarah Amanda',
          emailPemesan: 'sarah.amanda@email.com',
          teleponPemesan: '081234567890',
          biayaLayanan: 0,
        ),
      );
      if (lunas) {
        await repo.buatPembayaran(p.id, 'bca_va');
        await repo.simulasikanHasil(p.id, berhasil: true);
      }
      return p;
    }

    setUp(
      () => AuthRepository.instance.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      ),
    );

    test(
      'lunas -> refund "diajukan" tercatat & tetap ada setelah refresh',
      () async {
        final p = await pesan(lunas: true);
        await repo.batalkan(p.id, alasan: 'Rencana perjalanan berubah');
        final r = repo.ambilRefund(p.id)!;
        expect(r.status, StatusRefund.diajukan);
        expect(r.jumlah, 700000); // sama dengan pembayaran, tidak berubah
        expect(r.alasan, 'Rencana perjalanan berubah');
        // Status pembayaran tetap tercatat lunas (uang belum dikembalikan).
        expect(repo.pembayaranTerakhir(p.id)!.sudahLunas, isTrue);

        await pumpEventQueue();
        repo.muatUlang();
        expect(repo.ambilRefund(p.id)?.status, StatusRefund.diajukan);
      },
    );

    test('belum dibayar -> tidak ada refund', () async {
      final p = await pesan(lunas: false);
      await repo.batalkan(p.id, alasan: 'Alasan lainnya');
      expect(repo.ambilRefund(p.id), isNull);
    });

    testWidgets('Detail Pesanan menampilkan kartu Pengembalian Dana', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 2400));
      final p = (await tester.runAsync(() async {
        final p = await pesan(lunas: true);
        await repo.batalkan(p.id, alasan: 'Rencana perjalanan berubah');
        return p;
      }))!;
      await tester.pumpWidget(
        aplikasiDenganTumpukan([
          (Rute.beranda, null),
          (Rute.detailPesanan, p.id),
        ]),
      );
      await _tunggu(tester);
      expect(find.text('Pengembalian Dana'), findsOneWidget);
      expect(find.text('Diajukan • menunggu proses manual'), findsOneWidget);
      expect(find.textContaining('BELUM otomatis'), findsOneWidget);
    });
  });

  // ------------------------------------------------- B: data multibahasa
  group('B: data server multibahasa dengan fallback', () {
    test(
      'terjemahan dari API dipakai kalau ada; kalau tidak, teks asli',
      () async {
        final f = Fasilitas.fromJson({
          'id': 1,
          'wisata_id': 1,
          'nama': 'Area Parkir',
          'nama_en': 'Parking Area',
          'keterangan': 'Mobil & motor',
        });
        final w = Wisata.fromJson({
          'id': 9,
          'nama': 'Contoh',
          'deskripsi': 'Deskripsi asli',
          'deskripsi_en': 'Original description',
        });
        final t = Tiket.fromJson({
          'id': 1,
          'jenis': 'Dewasa',
          'keterangan': 'Usia 12 tahun ke atas',
        });

        // Bahasa Indonesia (bawaan): selalu teks asli.
        expect(teksData(f.nama, f.namaEn), 'Area Parkir');
        expect(tanpaTerjemahan([t.keteranganEn]), isFalse);

        await pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.idr);
        expect(teksData(f.nama, f.namaEn), 'Parking Area');
        expect(teksData(w.deskripsi, w.deskripsiEn), 'Original description');
        // Belum ada terjemahan -> teks asli + catatan fallback.
        expect(teksData(f.keterangan, f.keteranganEn), 'Mobil & motor');
        expect(teksData(t.keterangan, t.keteranganEn), 'Usia 12 tahun ke atas');
        expect(tanpaTerjemahan([t.keteranganEn]), isTrue);
        expect(tanpaTerjemahan([w.deskripsiEn]), isFalse);
        // Nama tetap (kategori, jenis tiket) diterjemahkan aplikasi.
        expect(trNama(t.jenis), 'Adult');
      },
    );

    testWidgets('Detail Wisata (English): catatan fallback & ulasan asli', (
      tester,
    ) async {
      await masuk(tester);
      await tester.binding.setSurfaceSize(const Size(390, 3200));
      await tester.runAsync(
        () => pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.idr),
      );
      await tester.pumpWidget(
        aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.detail, 1)]),
      );
      await _tunggu(tester);
      expect(find.text('About the Destination'), findsOneWidget);
      expect(
        find.textContaining('original language (Indonesian)'),
        findsOneWidget,
      );
      expect(
        find.text('Reviews are shown exactly as written by users.'),
        findsOneWidget,
      );
    });

    testWidgets('Detail Wisata (Indonesia): tanpa catatan fallback', (
      tester,
    ) async {
      await masuk(tester);
      await tester.binding.setSurfaceSize(const Size(390, 3200));
      await tester.pumpWidget(
        aplikasiDenganTumpukan([(Rute.beranda, null), (Rute.detail, 1)]),
      );
      await _tunggu(tester);
      expect(find.text('Tentang Destinasi'), findsOneWidget);
      expect(find.textContaining('original language'), findsNothing);
    });
  });

  // ------------------------------------------------------- H: kuliner
  group('H: halaman Kuliner', () {
    final repo = KulinerRepository();

    test(
      'data lengkap, tanpa harga/alamat; saring & cari dua bahasa',
      () async {
        final semua = await repo.cari();
        expect(semua.length, 7);
        for (final m in semua) {
          expect(m.nama, isNotEmpty);
          expect(m.asalDaerah, isNotEmpty);
          expect(m.deskripsi, isNotEmpty);
          expect(m.foto, startsWith('assets/images/contoh/kuliner_'));
        }
        final berkuah = await repo.cari(kategori: KategoriKuliner.berkuah);
        expect(berkuah.map((m) => m.nama), ['Bakso Malang']);
        expect((await repo.cari(kataKunci: 'Sumatra')).map((m) => m.nama), [
          'Arsik Ikan Mas',
        ]);
        expect((await repo.cari(kataKunci: 'sumatera')).map((m) => m.nama), [
          'Arsik Ikan Mas',
        ]);
        expect(
          (await repo.cari(kataKunci: 'fish dishes'))
              .map((m) => m.nama)
              .toSet(),
          {'Ikan Bakar', 'Arsik Ikan Mas'},
        );
        expect(await repo.cari(kataKunci: 'zzzz'), isEmpty);
      },
    );

    testWidgets('Jelajah > Kuliner: kategori, pencarian, empty state, detail', (
      tester,
    ) async {
      await masuk(tester);
      await tester.binding.setSurfaceSize(const Size(390, 2400));
      await tester.pumpWidget(aplikasiDi(Rute.beranda));
      await _tunggu(tester);
      await tester.tap(_menuBawah('Jelajah'));
      await _tunggu(tester);
      Finder diJelajah(Finder f) =>
          find.descendant(of: find.byType(JelajahScreen), matching: f);
      // Baris tombol kategori bisa digeser ke samping: geser sampai terlihat.
      Future<void> ketuk(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pump();
        await tester.tap(f);
        await _tunggu(tester);
      }

      await ketuk(diJelajah(find.text('Kuliner')).first);
      expect(
        diJelajah(find.text('Menampilkan 7 makanan khas')),
        findsOneWidget,
      );
      expect(diJelajah(find.text('Papeda')), findsOneWidget);

      await ketuk(diJelajah(find.text('Hidangan Ikan')).first);
      expect(
        diJelajah(find.text('Menampilkan 2 makanan khas')),
        findsOneWidget,
      );
      expect(diJelajah(find.text('Arsik Ikan Mas')), findsOneWidget);
      await ketuk(diJelajah(find.text('Semua')).last);

      await tester.enterText(diJelajah(find.byType(TextField)), 'Sumatra');
      await _tunggu(tester);
      expect(
        diJelajah(find.text('Menampilkan 1 makanan khas')),
        findsOneWidget,
      );

      await tester.enterText(diJelajah(find.byType(TextField)), 'zzzz');
      await _tunggu(tester);
      expect(diJelajah(find.text('Kuliner tidak ditemukan')), findsOneWidget);
      await ketuk(diJelajah(find.text('Tampilkan Semua Kuliner')));
      expect(
        diJelajah(find.text('Menampilkan 7 makanan khas')),
        findsOneWidget,
      );

      // Detail -> destinasi terkait (Papeda -> Raja Ampat).
      await ketuk(diJelajah(find.text('Papeda')));
      expect(find.text('Asal daerah: Papua & Maluku'), findsOneWidget);
      await ketuk(find.text('Lihat Destinasi Terkait'));
      expect(find.byType(DetailWisataScreen), findsOneWidget);
      expect(find.text('Raja Ampat'), findsWidgets);
    });
  });

  // ------------------------------------------------------- E: akun lokal
  group('E: akun baru tersimpan setelah refresh', () {
    final auth = AuthRepository.instance;

    String hex(List<int> b) =>
        b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

    test('PBKDF2-HMAC-SHA256 sesuai vektor uji standar', () {
      final p = utf8.encode('password'), s = utf8.encode('salt');
      expect(
        hex(SandiLokal.pbkdf2Sha256(p, s, 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        hex(SandiLokal.pbkdf2Sha256(p, s, 2)),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
    });

    test('daftar -> refresh -> login (email & telepon); kata sandi tidak '
        'tersimpan', () async {
      await auth.keluar();
      await auth.daftar(
        nama: 'Budi Santoso',
        email: 'budi@email.com',
        telepon: '081299998888',
        kataSandi: 'RahasiaBudi123',
      );
      await pumpEventQueue();

      // Kata sandi asli tidak ada di penyimpanan; yang ada hanya hash.
      final mentah = PenyimpananLokal.bacaTeks('akun_lokal_v1')!;
      expect(mentah, isNot(contains('RahasiaBudi123')));
      expect(mentah, contains('"hash"'));

      auth.muatUlangAkun(); // "refresh" browser
      final p = await auth.masuk(
        identitas: 'budi@email.com',
        kataSandi: 'RahasiaBudi123',
        ingatSaya: true,
      );
      expect(p.nama, 'Budi Santoso');
      expect(p.id, greaterThanOrEqualTo(1000));

      // Sesi "Ingat saya" pulih setelah refresh.
      auth.muatUlangAkun();
      expect(auth.pulihkanSesi()?.email, 'budi@email.com');

      await auth.keluar();
      expect(
        () => auth.masuk(
          identitas: 'budi@email.com',
          kataSandi: 'salah',
          ingatSaya: false,
        ),
        throwsA(isA<AuthException>()),
      );
      final lewatTelepon = await auth.masuk(
        identitas: '0812-9999 8888',
        kataSandi: 'RahasiaBudi123',
        ingatSaya: false,
      );
      expect(lewatTelepon.email, 'budi@email.com');
    });

    test(
      'J: akun baru tidak mewarisi data milik akun lama yang hilang',
      () async {
        // Data dari akun lama (id 1000 & 1001) yang dulu hanya ada di memori:
        // pesanan & notifikasinya masih tersimpan, akunnya sudah tidak ada.
        await PenyimpananLokal.simpanJson('data_pemesanan_v1', {
          'nomor_urut': 1,
          'pemesanan': [
            {
              'id': 1,
              'kode_booking': 'EXP-2026-00001',
              'user_id': 1000,
              'wisata_id': 1,
              'nama_wisata': 'Raja Ampat',
              'foto_wisata': '',
              'tanggal_kunjungan': '2026-12-01T00:00:00.000',
              'nama_pemesan': 'Akun Lama',
              'email_pemesan': 'lama@email.com',
              'telepon_pemesan': '081200000000',
              'total_harga': 700000,
              'status': 'menunggu_pembayaran',
              'created_at': '2026-11-10T10:00:00.000',
              'detail': [],
            },
          ],
          'pembayaran': [],
          'e_tiket': [],
        });
        await PenyimpananLokal.simpanJson('favorit_1001', [2]);
        PemesananRepository.instance.muatUlang();

        await auth.daftar(
          nama: 'Dewi Baru',
          email: 'dewi@email.com',
          telepon: '081255556666',
          kataSandi: 'dewi12345',
        );
        final p = await auth.masuk(
          identitas: 'dewi@email.com',
          kataSandi: 'dewi12345',
          ingatSaya: false,
        );
        expect(p.id, 1002); // melewati 1000 & 1001 yang masih punya data
        expect(PemesananRepository.instance.pesananSaya(), isEmpty);
        expect(FavoritRepository.instance.jumlah, 0);
        // Data lama tidak dihapus.
        expect(PenyimpananLokal.bacaJson('favorit_1001'), [2]);
      },
    );

    test('id akun unik; email/telepon ganda ditolak setelah refresh', () async {
      await auth.daftar(
        nama: 'Akun Satu',
        email: 'satu@email.com',
        telepon: '081211110001',
        kataSandi: 'kataSandi1',
      );
      auth.muatUlangAkun();
      await auth.daftar(
        nama: 'Akun Dua',
        email: 'dua@email.com',
        telepon: '081211110002',
        kataSandi: 'kataSandi2',
      );
      auth.muatUlangAkun();
      expect(
        () => auth.daftar(
          nama: 'Kembar',
          email: 'SATU@email.com',
          telepon: '081211110003',
          kataSandi: 'kataSandi3',
        ),
        throwsA(isA<AuthException>()),
      );
      final satu = await auth.masuk(
        identitas: 'satu@email.com',
        kataSandi: 'kataSandi1',
        ingatSaya: false,
      );
      final dua = await auth.masuk(
        identitas: 'dua@email.com',
        kataSandi: 'kataSandi2',
        ingatSaya: false,
      );
      expect(satu.id, isNot(dua.id));
    });

    test(
      'profil & favorit akun baru tetap ada setelah logout & login',
      () async {
        await auth.daftar(
          nama: 'Citra',
          email: 'citra@email.com',
          telepon: '081233334444',
          kataSandi: 'citra12345',
        );
        Future<void> masukCitra() => auth.masuk(
          identitas: 'citra@email.com',
          kataSandi: 'citra12345',
          ingatSaya: false,
        );
        await masukCitra();
        await auth.perbaruiProfil(nama: 'Citra Dewi', telepon: '081233334444');
        final fav = FavoritRepository.instance;
        await fav.ubah(3);
        await auth.keluar();

        auth.muatUlangAkun();
        fav.muatUlang();
        await masukCitra();
        expect(auth.penggunaAktif!.nama, 'Citra Dewi');
        expect(fav.apakahFavorit(3), isTrue);
        expect(fav.jumlah, 1); // tidak tercampur favorit akun contoh
      },
    );
  });

  // ------------------------------------------------------- C: pencarian
  group('C: pencarian destinasi Indonesia & English', () {
    final repo = WisataRepository();
    final namaKategori = {for (final k in DataContoh.kategori) k.id: k.nama};

    /// Wisata yang SEHARUSNYA ditemukan: punya kategori/subkategori/label
    /// bernama [konsep] (misal "Pantai").
    Set<int> seharusnya(String konsep) => {
      for (final w in DataContoh.wisata)
        if ([
          namaKategori[w.kategoriId],
          namaKategori[w.subkategoriId],
          ...w.label,
        ].contains(konsep))
          w.id,
    };

    Future<List<int>> cari(String kata) async =>
        (await repo.cari(FilterWisata(kataKunci: kata)))
            .map((w) => w.id)
            .toList();

    for (final (en, id) in [
      ('Beach', 'Pantai'),
      ('Mountain', 'Gunung'),
      ('Lake', 'Danau'),
      ('Waterfall', 'Air Terjun'),
    ]) {
      for (final bahasa in Bahasa.values) {
        test(
          '"$en" menemukan semua wisata $id (aplikasi: ${bahasa.nama})',
          () async {
            await pref.simpan(bahasa: bahasa, mataUang: MataUang.idr);
            final target = seharusnya(id);
            expect(target, isNotEmpty, reason: 'data contoh punya $id');

            final hasilEn = await cari(en);
            expect(hasilEn.toSet(), target, reason: 'tepat, tanpa hasil lain');
            expect(
              hasilEn.length,
              hasilEn.toSet().length,
              reason: 'tanpa dobel',
            );
            // Huruf kecil juga bisa, dan kata Indonesia tetap berfungsi.
            expect((await cari(en.toLowerCase())).toSet(), target);
            expect((await cari(id)).toSet(), containsAll(target));
          },
        );
      }
    }

    test('hasil tidak relevan tidak muncul', () async {
      final bromo = DataContoh.wisata.firstWhere(
        (w) => w.nama.contains('Bromo'),
      );
      expect(await cari('beach'), isNot(contains(bromo.id)));
      expect(await cari('lake'), isNot(contains(bromo.id)));
      expect(await cari('zzzz'), isEmpty);
    });
  });

  // ------------------------------------------------------- F: notifikasi
  group('F: notifikasi lama mengikuti bahasa aktif', () {
    final notif = NotifikasiRepository.instance;

    /// Notifikasi persis seperti yang tersimpan SEBELUM perbaikan:
    /// hanya kalimat Bahasa Indonesia, tanpa kode jenis.
    Map<String, Object?> lama(
      int id,
      String kategori,
      String judul,
      String isi, {
      bool dibaca = false,
      String? kunci,
    }) => {
      'id': id,
      'user_id': 1,
      'kategori': kategori,
      'judul': judul,
      'isi': isi,
      'created_at': '2026-11-11T10:00:00.000',
      'sudah_dibaca': dibaca,
      'pemesanan_id': kunci == null ? 1 : null,
      'kunci': kunci,
    };

    setUp(() async {
      await AuthRepository.instance.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'jelajah123',
        ingatSaya: false,
      );
      await PenyimpananLokal.simpanJson('notifikasi_v1', [
        lama(
          1,
          'konfirmasi_pemesanan',
          'Pesanan EXP-2026-00001 dibuat',
          'Raja Ampat, 12 Nov 2026 (3 tiket). Selesaikan pembayaran agar '
              'e-tiket terbit.',
          dibaca: true,
        ),
        lama(
          2,
          'pembayaran_menunggu',
          'Menunggu pembayaran EXP-2026-00001',
          'Selesaikan pembayaran Rp 875.000 lewat BCA Virtual Account '
              'sebelum 11 Nov 2026, 19.23.',
        ),
        lama(
          3,
          'pembayaran_berhasil',
          'Pembayaran berhasil! E-tiket Raja Ampat terbit',
          'Pesanan EXP-2026-00001 lunas (simulasi). Tunjukkan e-tiket saat '
              'berkunjung pada 12 Nov 2026.',
        ),
        lama(
          4,
          'informasi_aplikasi',
          'Selamat datang di Explore Indonesia',
          'Status pesanan dan pembayaranmu akan muncul di sini.',
          kunci: 'sambutan',
          dibaca: true,
        ),
        lama(5, 'informasi_aplikasi', 'Info lain dari versi lama', 'Isi.'),
      ]);
      notif.muatUlang(); // seperti membuka aplikasi lagi
    });

    String judul(int id) =>
        teksNotifikasi(notif.milikSaya().firstWhere((n) => n.id == id)).judul;
    String isi(int id) =>
        teksNotifikasi(notif.milikSaya().firstWhere((n) => n.id == id)).isi;

    test('tampil dalam English tanpa dibuat ulang', () async {
      await pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.idr);
      expect(judul(1), 'Booking EXP-2026-00001 created');
      expect(
        isi(1),
        'Raja Ampat, 12 Nov 2026 (3 tickets). Complete the '
        'payment so your e-ticket can be issued.',
      );
      expect(judul(2), 'Awaiting payment for EXP-2026-00001');
      expect(
        isi(2),
        'Pay Rp 875.000 via BCA Virtual Account before '
        '11 Nov 2026, 19.23.',
      );
      expect(judul(3), 'Payment successful! E-ticket for Raja Ampat issued');
      expect(judul(4), 'Welcome to Explore Indonesia');
      // Tidak dikenali -> fallback teks asli (tidak hilang, tidak error).
      expect(judul(5), 'Info lain dari versi lama');
      // Tidak ada notifikasi yang dibuat ulang / dobel.
      expect(notif.milikSaya().length, 5);
    });

    test('kembali ke Indonesia & status dibaca tetap tersimpan', () async {
      expect(judul(1), 'Pesanan EXP-2026-00001 dibuat');
      expect(isi(2), contains('sebelum 11 Nov 2026, 19.23'));
      final status = {for (final n in notif.milikSaya()) n.id: n.sudahDibaca};
      expect(status, {1: true, 2: false, 3: false, 4: true, 5: false});

      // Hasil migrasi (kode jenis) ikut disimpan.
      await pumpEventQueue();
      final tersimpan = PenyimpananLokal.bacaJson('notifikasi_v1') as List;
      expect(tersimpan.where((n) => (n as Map)['kode'] != null).length, 4);
      notif.muatUlang();
      expect(notif.jumlahBelumDibaca, 3);
    });

    test('notifikasi server digabung tanpa dobel (struktur integrasi)', () {
      final dariServer = Notifikasi(
        id: 77,
        userId: 1,
        kategori: KategoriNotifikasi.informasiAplikasi,
        judul: 'Dari server',
        isi: 'Contoh',
        waktu: DateTime(2026, 11, 11),
        sumber: SumberNotifikasi.server,
      );
      notif.gabungkanDariServer([dariServer]);
      notif.gabungkanDariServer([dariServer]);
      expect(
        notif.milikSaya().where((n) => n.sumber == SumberNotifikasi.server),
        hasLength(1),
      );
    });
  });
}
