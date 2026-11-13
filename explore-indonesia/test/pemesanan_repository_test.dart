// Tes alur pemesanan & pembayaran SIMULASI di PemesananRepository.
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/pemesanan_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/detail_wisata.dart';
import 'package:explore_indonesia/models/draf_pemesanan.dart';
import 'package:explore_indonesia/models/status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final repo = PemesananRepository.instance;
  late DetailWisata rajaAmpat;

  // Notifikasi menulis tanggal berbahasa Indonesia (di aplikasi disiapkan
  // oleh main.dart).
  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    repo.bersihkan();
    await AuthRepository.instance.masuk(
      identitas: 'sarah.amanda@email.com',
      kataSandi: 'jelajah123',
      ingatSaya: false,
    );
    rajaAmpat = (await WisataRepository().ambilDetailLengkap(1))!;
  });

  DrafPemesanan draf({int dewasa = 2, int anak = 1, DateTime? tanggal}) {
    final dewasaT = rajaAmpat.tiket.firstWhere((t) => t.jenis == 'Dewasa');
    final anakT = rajaAmpat.tiket.firstWhere((t) => t.jenis == 'Anak-anak');
    return DrafPemesanan(
      wisata: rajaAmpat.wisata,
      tanggalKunjungan: tanggal ?? DateTime.now().add(const Duration(days: 3)),
      jumlahPerTiket: {dewasaT.id: dewasa, anakT.id: anak},
      daftarTiket: rajaAmpat.tiket,
      namaPemesan: 'Sarah Amanda',
      emailPemesan: 'sarah.amanda@email.com',
      teleponPemesan: '081234567890',
      biayaLayanan: PemesananRepository.biayaLayanan,
    );
  }

  test('detail lengkap Raja Ampat berisi galeri, tiket, kuliner', () {
    expect(rajaAmpat.semuaFoto.length, greaterThanOrEqualTo(2));
    expect(rajaAmpat.tiket.map((t) => t.jenis), contains('Dewasa'));
    expect(rajaAmpat.kuliner, isNotEmpty);
    expect(rajaAmpat.aktivitas.every((a) => a.wisataId == 1), isTrue);
  });

  test('total dihitung otomatis: 2 dewasa + 1 anak', () async {
    final d = draf();
    expect(d.subtotal, 2 * 350000 + 175000);
    final p = await repo.buatPemesanan(d);
    expect(p.totalHarga, 875000);
    expect(p.jumlahTiket, 3);
    expect(p.status, StatusPemesanan.menungguPembayaran);
    expect(p.kodeBooking, startsWith('EXP-'));
  });

  test('tanggal di masa lalu ditolak', () async {
    expect(
      () => repo.buatPemesanan(
        draf(tanggal: DateTime.now().subtract(const Duration(days: 1))),
      ),
      throwsA(isA<PemesananException>()),
    );
  });

  test('tanpa tiket ditolak', () async {
    expect(
      () => repo.buatPemesanan(draf(dewasa: 0, anak: 0)),
      throwsA(isA<PemesananException>()),
    );
  });

  test('VA: menunggu -> berhasil -> lunas & e-tiket terbit', () async {
    final p = await repo.buatPemesanan(draf());
    final b = await repo.buatPembayaran(p.id, 'bca_va');
    expect(b.status, StatusPembayaran.menunggu);
    expect(b.nomorVa, startsWith('8077'));
    expect(b.sudahLunas, isFalse);
    expect(
      repo.ambilETiket(p.id),
      isNull,
      reason: 'belum bayar = belum ada tiket',
    );

    final hasil = await repo.simulasikanHasil(p.id, berhasil: true);
    expect(hasil.sudahLunas, isTrue);
    expect(repo.ambilPemesanan(p.id)!.status, StatusPemesanan.aktif);
    expect(repo.ambilETiket(p.id)!.kodeQr, contains('DEMO'));
  });

  test('gagal lalu coba lagi dengan metode lain', () async {
    final p = await repo.buatPemesanan(draf());
    await repo.buatPembayaran(p.id, 'gopay');
    final gagal = await repo.simulasikanHasil(p.id, berhasil: false);
    expect(gagal.status, StatusPembayaran.gagal);
    expect(repo.ambilETiket(p.id), isNull);
    expect(
      repo.ambilPemesanan(p.id)!.status,
      StatusPemesanan.menungguPembayaran,
    );

    await repo.buatPembayaran(p.id, 'qris');
    final ok = await repo.simulasikanHasil(p.id, berhasil: true);
    expect(ok.metode, 'qris');
    expect(ok.sudahLunas, isTrue);
  });

  test(
    'bayar di lokasi: tidak pernah lunas sebelum petugas konfirmasi',
    () async {
      final p = await repo.buatPemesanan(draf());
      final b = await repo.buatPembayaran(p.id, 'bayar_di_lokasi');
      expect(b.status, StatusPembayaran.menunggu);
      expect(b.nomorVa, isNull);

      // Simulasi "berhasil" online tidak boleh dipakai untuk bayar di lokasi.
      expect(
        () => repo.simulasikanHasil(p.id, berhasil: true),
        throwsA(isA<PemesananException>()),
      );
      expect(repo.pembayaranTerakhir(p.id)!.sudahLunas, isFalse);

      final lunas = await repo.simulasikanKonfirmasiPetugas(p.id);
      expect(lunas.sudahLunas, isTrue);
      expect(repo.ambilETiket(p.id), isNotNull);
    },
  );

  test('lewat batas waktu -> kedaluwarsa', () async {
    final p = await repo.buatPemesanan(draf());
    await repo.buatPembayaran(p.id, 'bri_va');
    repo.sekarang = () => DateTime.now().add(const Duration(hours: 2));
    expect(repo.pembayaranTerakhir(p.id)!.status, StatusPembayaran.kedaluwarsa);
  });
}
