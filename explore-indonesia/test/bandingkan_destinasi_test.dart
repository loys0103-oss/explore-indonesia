import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:explore_indonesia/data/preferensi_repository.dart';
import 'package:explore_indonesia/data/sumber_wisata.dart';
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/kategori.dart';
import 'package:explore_indonesia/models/preferensi.dart';
import 'package:explore_indonesia/models/wisata.dart';
import 'package:explore_indonesia/screens/bandingkan/bandingkan_destinasi_screen.dart';
import 'package:explore_indonesia/screens/jelajah/jelajah_screen.dart';
import 'package:explore_indonesia/theme/app_theme.dart';
import 'package:explore_indonesia/widgets/chip_pilihan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Wisata wisata(int id, String nama, int kategori, int harga) => Wisata.fromJson({
  'id': id,
  'nama': nama,
  'kategori_id': kategori,
  'harga_mulai': harga,
  'lokasi': 'Jawa Timur',
  'rating': 4.5,
  'jumlah_ulasan': 8,
});

final destinasi = [
  wisata(101, 'Pantai Satu', 2, 50000),
  wisata(102, 'Gunung Dua', 1, 75000),
  wisata(103, 'Danau Tiga', 1, 50000),
];

class _SumberTes extends SumberWisata {
  @override
  Future<List<Wisata>> ambilSemua() async => destinasi;

  @override
  Future<PelengkapDetail> ambilPelengkap(Wisata wisata) async =>
      const PelengkapDetail();
}

Future<void> tunggu(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> pilih(WidgetTester tester, int id) async {
  final pilihan = find.byKey(ValueKey('pilih-bandingkan-$id'));
  await tester.scrollUntilVisible(
    pilihan,
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(pilihan);
  await tester.pumpAndSettle();
}

Widget aplikasi(Widget child, {double skala = 1}) => MaterialApp(
  theme: AppTheme.light,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(skala), disableAnimations: true),
    child: child!,
  ),
  home: Scaffold(body: child),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    PreferensiRepository.instance.muatUlang();
    final sumberLama = WisataRepository.sumber;
    WisataRepository.sumber = _SumberTes();
    addTearDown(() => WisataRepository.sumber = sumberLama);
  });

  testWidgets('Pilih lintas filter, maksimal dua, kembali dan batalkan', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int? dibuka;
    await tester.pumpWidget(
      aplikasi(
        JelajahScreen(onBukaWisata: (w) => dibuka = w.id, onFavorit: (_) {}),
      ),
    );
    await tunggu(tester);
    await tester.tap(find.byKey(const ValueKey('mulai-bandingkan')));
    await tester.pumpAndSettle();
    final tombol = find.byKey(const ValueKey('lihat-perbandingan'));
    expect(tester.widget<ElevatedButton>(tombol).onPressed, isNull);
    await pilih(tester, 101);
    expect(find.text('1/2 destinasi dipilih'), findsOneWidget);

    // Filter berubah, pilihan Pantai tetap ada saat memilih destinasi Alam.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChipPilihan, 'Alam'));
    await tunggu(tester);
    expect(find.text('1/2 destinasi dipilih'), findsOneWidget);
    await pilih(tester, 102);
    expect(find.text('2/2 destinasi dipilih'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('pilih-bandingkan-103')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('pilih-bandingkan-103')),
          )
          .onChanged,
      isNull,
    );
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    expect(find.byType(BandingkanDestinasiScreen), findsOneWidget);
    expect(find.text('Pantai Satu'), findsOneWidget);
    expect(find.text('Gunung Dua'), findsOneWidget);
    expect(find.text('Rp 50.000'), findsOneWidget);
    await tester.tap(find.text('Lihat Detail').first);
    expect(dibuka, 101);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2/2 destinasi dipilih'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus Pantai Satu'));
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(tombol).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('batal-bandingkan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lihat-perbandingan')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Perbandingan tetap terbaca pada ponsel dengan teks besar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      aplikasi(
        BandingkanDestinasiScreen(
          destinasi: destinasi.take(2).toList(),
          kategori: const {1: Kategori(id: 1, nama: 'Alam', slug: 'alam')},
          onBukaWisata: (_) {},
        ),
        skala: 2,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Harga lebih rendah'), 160);
    expect(find.text('Harga lebih rendah'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Jam buka'), 160);
    expect(find.text('Belum tersedia'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English, USD dan harga sama tidak menandai pemenang', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(740, 375));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await PreferensiRepository.instance.simpan(
      bahasa: Bahasa.inggris,
      mataUang: MataUang.usd,
    );
    await tester.pumpWidget(
      aplikasi(
        BandingkanDestinasiScreen(
          destinasi: [destinasi[0], destinasi[2]],
          kategori: const {},
          onBukaWisata: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Compare Destinations'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Ticket price per person'), 120);
    expect(find.textContaining(r'US$3.13'), findsNWidgets(2));
    expect(find.text('Lower price'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
