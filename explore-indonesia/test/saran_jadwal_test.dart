// Tes fitur Saran Jadwal Otomatis (pengembangan Rencana Perjalanan).
//   flutter test test/saran_jadwal_test.dart
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/preferensi_repository.dart';
import 'package:explore_indonesia/data/rencana_repository.dart';
import 'package:explore_indonesia/data/saran_jadwal.dart';
import 'package:explore_indonesia/models/rencana_perjalanan.dart';
import 'package:explore_indonesia/screens/rencana/detail_rencana_screen.dart';
import 'package:explore_indonesia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

final repo = RencanaRepository.instance;

/// Rencana 3 hari berisi 6 destinasi yang semuanya masih di Hari 1:
/// 4 di Yogyakarta dan 2 di Magelang (diselang-seling).
Future<RencanaPerjalanan> rencanaBerantakan() async {
  final r = await repo.buat(
    judul: 'Liburan Yogyakarta 3 hari',
    tanggalMulai: DateTime(2026, 12, 24),
    jumlahHari: 3,
    anggaranPerOrang: 1000000,
  );
  for (final (id, nama, lokasi) in [
    (1, 'Malioboro', 'Yogyakarta'),
    (2, 'Borobudur', 'Magelang'),
    (3, 'Keraton', 'Yogyakarta'),
    (4, 'Taman Sari', 'yogyakarta '), // beda huruf & spasi, tetap sama
    (5, 'Punthuk Setumbu', 'Magelang'),
    (6, 'Prambanan', 'Yogyakarta'),
  ]) {
    await repo.tambahKunjungan(
      rencanaId: r.id,
      hari: 1,
      wisataId: id,
      namaWisata: nama,
      lokasi: lokasi,
      fotoUtama: '',
      hargaTiket: 10000,
    );
  }
  return repo.ambil(r.id)!;
}

List<String> namaHari(RencanaPerjalanan r, int hari) => [
  for (final k in r.kunjunganHari(hari)) k.namaWisata,
];

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    PreferensiRepository.instance.muatUlang();
    repo.muatUlang();
  });

  test('Dibagi rata dan lokasi yang sama dikumpulkan', () async {
    final r = await rencanaBerantakan();
    final r2 = r.salinDengan(kunjungan: SaranJadwal.susun(r));
    expect(namaHari(r2, 1), ['Malioboro', 'Keraton']);
    expect(namaHari(r2, 2), ['Taman Sari', 'Prambanan']);
    expect(namaHari(r2, 3), ['Borobudur', 'Punthuk Setumbu']);
  });

  test('Sisa destinasi masuk ke hari-hari awal, hari lebih = hari bebas', () {
    RencanaPerjalanan buat(int jumlahHari, int jumlahDestinasi) =>
        RencanaPerjalanan(
          id: 1,
          judul: 'x',
          tanggalMulai: DateTime(2026, 1, 1),
          jumlahHari: jumlahHari,
          dibuatPada: DateTime(2026),
          kunjungan: [
            for (var i = 1; i <= jumlahDestinasi; i++)
              KunjunganRencana(
                id: i,
                wisataId: i,
                namaWisata: 'W$i',
                lokasi: '',
                fotoUtama: '',
                hargaTiket: 0,
                hari: 1,
              ),
          ],
        );

    final a = buat(3, 5);
    final sa = a.salinDengan(kunjungan: SaranJadwal.susun(a));
    expect(
      [for (var h = 1; h <= 3; h++) sa.kunjunganHari(h).length],
      [2, 2, 1],
    );

    final b = buat(4, 2);
    final sb = b.salinDengan(kunjungan: SaranJadwal.susun(b));
    expect(
      [for (var h = 1; h <= 4; h++) sb.kunjunganHari(h).length],
      [1, 1, 0, 0],
    );
  });

  test('Biaya dan catatan tidak berubah, jadwal tersimpan', () async {
    var r = await rencanaBerantakan();
    final borobudur = r.kunjungan.firstWhere((k) => k.wisataId == 2);
    await repo.ubahKunjungan(
      r.id,
      borobudur.salinDengan(biayaMakan: 50000, catatan: 'Datang subuh'),
    );
    final biayaSebelum = repo.ambil(r.id)!.biaya.totalPerOrang;

    await repo.terapkanSaranJadwal(r.id);
    repo.muatUlang(); // seperti membuka aplikasi lagi
    r = repo.ambil(r.id)!;

    expect(r.kunjungan, hasLength(6));
    expect(r.biaya.totalPerOrang, biayaSebelum);
    final b = r.kunjungan.firstWhere((k) => k.wisataId == 2);
    expect(b.catatan, 'Datang subuh');
    expect(b.hari, 3);
    expect(SaranJadwal.samaDenganSekarang(r, SaranJadwal.susun(r)), isTrue);
  });

  testWidgets('Tombol Saran Jadwal: pratinjau lalu terapkan', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final r = await tester.runAsync(rencanaBerantakan);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: DetailRencanaScreen(rencanaId: r!.id),
      ),
    );
    await tester.pumpAndSettle();

    final tombol = find.byKey(const ValueKey('tombol-saran-jadwal'));
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    // Pratinjau tampil, jadwal asli belum berubah.
    expect(find.byKey(const ValueKey('pratinjau-hari-3')), findsOneWidget);
    expect(namaHari(repo.ambil(r.id)!, 1), hasLength(6));

    final terapkan = find.byKey(const ValueKey('terapkan-saran-jadwal'));
    await tester.ensureVisible(terapkan);
    await tester.pumpAndSettle();
    await tester.tap(terapkan);
    await tester.pumpAndSettle();

    final baru = repo.ambil(r.id)!;
    expect(namaHari(baru, 3), ['Borobudur', 'Punthuk Setumbu']);
    expect(find.text('Jadwal disusun ulang otomatis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
