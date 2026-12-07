// Tes fitur Rencana Perjalanan & Anggaran.
//   flutter test test/rencana_perjalanan_test.dart
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/preferensi_repository.dart';
import 'package:explore_indonesia/data/rencana_repository.dart';
import 'package:explore_indonesia/models/rencana_perjalanan.dart';
import 'package:explore_indonesia/screens/rencana/detail_rencana_screen.dart';
import 'package:explore_indonesia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

final repo = RencanaRepository.instance;

/// Rencana contoh: 3 hari, 2 orang, anggaran Rp200.000/orang,
/// berisi Candi (Rp50.000) dan Pantai (Rp25.000) di hari 1.
Future<RencanaPerjalanan> rencanaContoh() async {
  final r = await repo.buat(
    judul: 'Liburan Yogyakarta',
    tanggalMulai: DateTime(2026, 12, 24),
    jumlahHari: 3,
    jumlahOrang: 2,
    anggaranPerOrang: 200000,
  );
  for (final (id, nama, harga) in [
    (1, 'Candi Contoh', 50000),
    (2, 'Pantai Contoh', 25000),
  ]) {
    await repo.tambahKunjungan(
      rencanaId: r.id,
      hari: 1,
      wisataId: id,
      namaWisata: nama,
      lokasi: 'DI Yogyakarta',
      fotoUtama: '',
      hargaTiket: harga,
    );
  }
  return repo.ambil(r.id)!;
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    PreferensiRepository.instance.muatUlang();
    repo.muatUlang();
  });

  test('Biaya dihitung dari tiket, transportasi, dan makan', () async {
    var r = await rencanaContoh();
    expect(r.biaya.tiket, 75000);

    final candi = r.kunjunganHari(1).first;
    await repo.ubahKunjungan(
      r.id,
      candi.salinDengan(biayaTransportasi: 100000, biayaMakan: 50000),
    );
    r = repo.ambil(r.id)!;
    final b = r.biaya;
    expect(b.totalPerOrang, 225000); // 75.000 + 100.000 + 50.000
    expect(b.totalSemuaOrang, 450000); // x 2 orang
    expect(b.melebihiAnggaran, isTrue);
    expect(b.sisaPerOrang, -25000);
  });

  test('Tanggal per hari dan pindah hari ke urutan terakhir', () async {
    var r = await rencanaContoh();
    expect(r.tanggalHari(3), DateTime(2026, 12, 26));

    final candi = r.kunjunganHari(1).first;
    await repo.ubahKunjungan(r.id, candi.salinDengan(hari: 2));
    r = repo.ambil(r.id)!;
    expect(r.kunjunganHari(1).map((k) => k.namaWisata), ['Pantai Contoh']);
    expect(r.kunjunganHari(2).map((k) => k.namaWisata), ['Candi Contoh']);
  });

  test('Urutan kunjungan bisa digeser dalam satu hari', () async {
    var r = await rencanaContoh();
    final pantai = r.kunjunganHari(1).last;
    await repo.geserKunjungan(r.id, pantai.id, naik: true);
    r = repo.ambil(r.id)!;
    expect(r.kunjunganHari(1).map((k) => k.namaWisata), [
      'Pantai Contoh',
      'Candi Contoh',
    ]);
    // Sudah paling atas -> tidak berubah.
    await repo.geserKunjungan(r.id, pantai.id, naik: true);
    expect(repo.ambil(r.id)!.kunjunganHari(1).first.namaWisata, 'Pantai Contoh');
  });

  test('Mengurangi jumlah hari tidak menghapus kunjungan', () async {
    var r = await rencanaContoh();
    final candi = r.kunjunganHari(1).first;
    await repo.ubahKunjungan(r.id, candi.salinDengan(hari: 3));
    r = repo.ambil(r.id)!;
    await repo.perbarui(r.salinDengan(jumlahHari: 2));
    r = repo.ambil(r.id)!;
    expect(r.kunjungan, hasLength(2));
    expect(r.kunjunganHari(2).map((k) => k.namaWisata), ['Candi Contoh']);
  });

  test('Rencana tetap ada setelah aplikasi dibuka ulang, bisa dihapus', () async {
    final r = await rencanaContoh();
    repo.muatUlang(); // seperti membuka aplikasi lagi
    final lagi = repo.ambil(r.id)!;
    expect(lagi.judul, 'Liburan Yogyakarta');
    expect(lagi.kunjungan, hasLength(2));
    expect(lagi.anggaranPerOrang, 200000);

    await repo.hapus(r.id);
    repo.muatUlang();
    expect(repo.semua, isEmpty);
  });

  testWidgets('Halaman jadwal menampilkan hari, anggaran, dan urutan', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final r = await tester.runAsync(rencanaContoh);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: DetailRencanaScreen(rencanaId: r!.id),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Liburan Yogyakarta'), findsOneWidget);
    expect(find.byKey(const ValueKey('kartu-anggaran')), findsOneWidget);
    expect(find.text('Rp 75.000'), findsWidgets); // tiket & total per orang
    expect(find.text('Sisa anggaran Rp 125.000 per orang'), findsOneWidget);

    // Gulir sampai TOMBOLNYA terlihat (bukan hanya nama destinasinya),
    // supaya tap tidak jatuh di luar layar.
    final tombolTurun = find.byTooltip('Pindah ke bawah').first;
    await tester.ensureVisible(tombolTurun);
    await tester.pumpAndSettle();
    await tester.tap(tombolTurun);
    await tester.pumpAndSettle();
    expect(
      repo.ambil(r.id)!.kunjunganHari(1).first.namaWisata,
      'Pantai Contoh',
    );
    expect(tester.takeException(), isNull);
  });
}
