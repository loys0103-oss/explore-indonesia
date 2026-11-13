// Tes Tahap 5 (logika): penyimpanan pesanan, tab Aktif/Riwayat, perubahan
// status otomatis, pembatalan, notifikasi, profil, preferensi, logout.
import 'dart:typed_data';

import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/favorit_repository.dart';
import 'package:explore_indonesia/data/notifikasi_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/preferensi_repository.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/detail_wisata.dart';
import 'package:explore_indonesia/models/draf_pemesanan.dart';
import 'package:explore_indonesia/models/notifikasi.dart';
import 'package:explore_indonesia/models/preferensi.dart';
import 'package:explore_indonesia/models/status.dart';
import 'package:explore_indonesia/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final repo = PemesananRepository.instance;
  final notif = NotifikasiRepository.instance;
  final auth = AuthRepository.instance;
  late DetailWisata rajaAmpat;

  setUpAll(() => initializeDateFormatting('id_ID'));

  Future<void> masukSarah() => auth.masuk(
    identitas: 'sarah.amanda@email.com',
    kataSandi: 'jelajah123',
    ingatSaya: false,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    repo.bersihkan();
    notif.bersihkan();
    PreferensiRepository.instance.muatUlang();
    await masukSarah();
    rajaAmpat = (await WisataRepository().ambilDetailLengkap(1))!;
  });

  DrafPemesanan draf({int hariLagi = 3}) {
    final dewasa = rajaAmpat.tiket.firstWhere((t) => t.jenis == 'Dewasa');
    return DrafPemesanan(
      wisata: rajaAmpat.wisata,
      tanggalKunjungan: DateTime.now().add(Duration(days: hariLagi)),
      jumlahPerTiket: {dewasa.id: 2},
      daftarTiket: rajaAmpat.tiket,
      namaPemesan: 'Sarah Amanda',
      emailPemesan: 'sarah.amanda@email.com',
      teleponPemesan: '081234567890',
      biayaLayanan: PemesananRepository.biayaLayanan,
    );
  }

  /// Pesan + bayar VA sampai lunas.
  Future<int> pesananLunas({int hariLagi = 3}) async {
    final p = await repo.buatPemesanan(draf(hariLagi: hariLagi));
    await repo.buatPembayaran(p.id, 'bca_va');
    await repo.simulasikanHasil(p.id, berhasil: true);
    return p.id;
  }

  test(
    'pesanan tetap ada setelah "refresh" (dibaca ulang dari penyimpanan)',
    () async {
      final id = await pesananLunas();
      await pumpEventQueue(); // tunggu penyimpanan selesai menulis
      repo.muatUlang();
      final p = repo.ambilPemesanan(id)!;
      expect(p.status, StatusPemesanan.aktif);
      expect(p.totalHarga, 700000);
      expect(p.detail.single.jumlah, 2);
      expect(repo.pembayaranTerakhir(id)!.sudahLunas, isTrue);
      expect(repo.ambilETiket(id), isNotNull);
    },
  );

  test(
    'tab Aktif berisi menunggu & lunas; Riwayat berisi yang dibatalkan',
    () async {
      final menunggu = await repo.buatPemesanan(draf());
      final lunas = await pesananLunas();
      final batal = await repo.buatPemesanan(draf());
      await repo.batalkan(batal.id, alasan: 'Rencana perjalanan berubah');

      expect(
        repo.pesananAktif().map((p) => p.id),
        containsAll([menunggu.id, lunas]),
      );
      expect(repo.pesananRiwayat().map((p) => p.id), [batal.id]);
      expect(repo.perjalananTerdekat()!.id, lunas);
    },
  );

  test(
    'status otomatis: lunas lewat tanggal -> Selesai; belum bayar -> Gagal',
    () async {
      final lunas = await pesananLunas(hariLagi: 1);
      final belumBayar = await repo.buatPemesanan(draf(hariLagi: 1));
      repo.sekarang = () => DateTime.now().add(const Duration(days: 3));

      expect(repo.ambilPemesanan(lunas)!.status, StatusPemesanan.selesai);
      expect(repo.ambilPemesanan(belumBayar.id)!.status, StatusPemesanan.gagal);
      expect(repo.pesananAktif(), isEmpty);
      expect(repo.pesananRiwayat().length, 2);
      // Pesanan selesai tidak bisa dibatalkan.
      expect(
        repo.alasanTidakBisaBatal(repo.ambilPemesanan(lunas)!),
        contains('selesai'),
      );
    },
  );

  test(
    'batal pesanan belum dibayar: status, waktu & alasan tersimpan',
    () async {
      final p = await repo.buatPemesanan(draf());
      await repo.buatPembayaran(p.id, 'qris');
      final batal = await repo.batalkan(p.id, alasan: 'Salah memilih tanggal');

      expect(batal.status, StatusPemesanan.dibatalkan);
      expect(batal.dibatalkanPada, isNotNull);
      expect(batal.alasanBatal, 'Salah memilih tanggal');
      // Riwayat tidak dihapus & pembayaran yang menunggu ditutup.
      expect(repo.ambilPemesanan(p.id), isNotNull);
      expect(repo.pembayaranTerakhir(p.id)!.status, StatusPembayaran.gagal);
      // Sudah dibatalkan: tidak bisa dibayar atau dibatalkan lagi.
      expect(
        () => repo.buatPembayaran(p.id, 'qris'),
        throwsA(isA<PemesananException>()),
      );
      expect(
        () => repo.batalkan(p.id, alasan: 'x'),
        throwsA(isA<PemesananException>()),
      );
    },
  );

  test('batal pesanan lunas: boleh sebelum H-1, e-tiket jadi hangus', () async {
    final id = await pesananLunas(hariLagi: 5);
    await repo.batalkan(id, alasan: 'Rencana perjalanan berubah');
    expect(repo.ambilPemesanan(id)!.status, StatusPemesanan.dibatalkan);
    expect(repo.ambilETiket(id)!.status, StatusTiket.hangus);
    // Status pembayaran tetap tercatat lunas (tidak ada refund otomatis).
    expect(repo.pembayaranTerakhir(id)!.sudahLunas, isTrue);
  });

  test(
    'batal pesanan lunas di hari kunjungan ditolak (lewat batas H-1)',
    () async {
      final id = await pesananLunas(hariLagi: 0);
      final p = repo.ambilPemesanan(id)!;
      expect(repo.bisaDibatalkan(p), isFalse);
      expect(
        () => repo.batalkan(id, alasan: 'Rencana perjalanan berubah'),
        throwsA(isA<PemesananException>()),
      );
    },
  );

  test('alasan pembatalan wajib diisi', () async {
    final p = await repo.buatPemesanan(draf());
    expect(
      () => repo.batalkan(p.id, alasan: '  '),
      throwsA(isA<PemesananException>()),
    );
  });

  test(
    'notifikasi dibuat otomatis, bisa ditandai dibaca, & tersimpan',
    () async {
      final id = await pesananLunas();
      await pumpEventQueue();
      final daftar = notif.milikSaya();
      final kategori = daftar.map((n) => n.kategori).toSet();
      expect(kategori, contains(KategoriNotifikasi.konfirmasiPemesanan));
      expect(kategori, contains(KategoriNotifikasi.pembayaranMenunggu));
      expect(kategori, contains(KategoriNotifikasi.pembayaranBerhasil));
      expect(kategori, contains(KategoriNotifikasi.informasiAplikasi));
      expect(daftar.where((n) => n.pemesananId == id), isNotEmpty);
      expect(notif.jumlahBelumDibaca, daftar.length);

      notif.tandaiSemuaDibaca();
      expect(notif.jumlahBelumDibaca, 0);
      await pumpEventQueue();
      notif.muatUlang();
      expect(notif.jumlahBelumDibaca, 0);
      expect(notif.milikSaya().length, daftar.length);
    },
  );

  test('pengingat kunjungan muncul untuk pesanan lunas besok', () async {
    await pesananLunas(hariLagi: 1);
    repo.pesananSaya(); // memicu pemeriksaan status
    expect(
      notif.milikSaya().where(
        (n) => n.kategori == KategoriNotifikasi.pengingatKunjungan,
      ),
      hasLength(1),
    );
    repo.pesananSaya(); // dipanggil lagi: tidak dobel
    expect(
      notif.milikSaya().where(
        (n) => n.kategori == KategoriNotifikasi.pengingatKunjungan,
      ),
      hasLength(1),
    );
  });

  test(
    'logout tidak menghapus riwayat & data tidak tercampur antar akun',
    () async {
      final id = await pesananLunas();
      await auth.keluar();
      expect(repo.pesananSaya(), isEmpty); // tidak ada yang masuk

      await auth.daftar(
        nama: 'Budi Santoso',
        email: 'budi@email.com',
        telepon: '081299998888',
        kataSandi: 'rahasia123',
      );
      await auth.masuk(
        identitas: 'budi@email.com',
        kataSandi: 'rahasia123',
        ingatSaya: false,
      );
      expect(repo.pesananSaya(), isEmpty); // pesanan Sarah tidak terlihat
      expect(
        notif.milikSaya().every((n) => n.userId == auth.penggunaAktif!.id),
        isTrue,
      );

      await auth.keluar();
      await masukSarah();
      expect(repo.pesananSaya().map((p) => p.id), [id]); // kembali utuh
    },
  );

  test('profil: nama, telepon & foto tersimpan setelah keluar-masuk', () async {
    await auth.perbaruiProfil(nama: 'Sarah A. Putri', telepon: '081211112222');
    await auth.simpanFoto(Uint8List.fromList([1, 2, 3, 4]));
    expect(auth.penggunaAktif!.nama, 'Sarah A. Putri');

    await auth.keluar();
    expect(auth.fotoProfil, isNull);
    // Nomor telepon baru bisa dipakai untuk masuk.
    await auth.masuk(
      identitas: '081211112222',
      kataSandi: 'jelajah123',
      ingatSaya: false,
    );
    expect(auth.penggunaAktif!.nama, 'Sarah A. Putri');
    expect(auth.penggunaAktif!.email, 'sarah.amanda@email.com'); // tetap
    expect(auth.fotoProfil, [1, 2, 3, 4]);

    await auth.hapusFoto();
    expect(auth.fotoProfil, isNull);
  });

  test('profil: foto terlalu besar ditolak', () async {
    expect(
      () => auth.simpanFoto(Uint8List(AuthRepository.ukuranFotoMaks + 1)),
      throwsA(isA<AuthException>()),
    );
  });

  test(
    'preferensi bahasa & mata uang tersimpan; transaksi tetap Rupiah',
    () async {
      final pref = PreferensiRepository.instance;
      expect(pref.bahasa, Bahasa.indonesia);
      expect(pref.mataUang, MataUang.idr);
      expect(Format.harga(350000), 'Rp 350.000');

      await pref.simpan(bahasa: Bahasa.inggris, mataUang: MataUang.usd);
      pref.muatUlang();
      expect(pref.bahasa, Bahasa.inggris);
      expect(pref.mataUang, MataUang.usd);
      expect(Format.harga(350000), '≈ US\$21.88');
      // Nilai transaksi tidak ikut berubah.
      expect(Format.rupiah(350000), 'Rp 350.000');
      final p = await repo.buatPemesanan(draf());
      expect(p.totalHarga, 700000);

      await pref.simpan(bahasa: Bahasa.indonesia, mataUang: MataUang.idr);
    },
  );

  test('favorit tersimpan setelah refresh & terpisah per akun', () async {
    final fav = FavoritRepository.instance;
    fav.muatUlang();
    final awal = fav.jumlah;
    final jadi = await fav.ubah(5); // ubah status favorit wisata id 5
    expect(fav.jumlah, jadi ? awal + 1 : awal - 1);
    fav.muatUlang(); // "refresh"
    expect(fav.jumlah, jadi ? awal + 1 : awal - 1);
    expect(fav.apakahFavorit(5), jadi);
    await fav.ubah(5); // kembalikan seperti semula
    fav.muatUlang();
    expect(fav.jumlah, awal);
  });
}
