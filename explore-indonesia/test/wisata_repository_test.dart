// Tes pencarian, filter, dan urutan di WisataRepository.
import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/models/filter_wisata.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repo = WisataRepository();

  Future<List<String>> nama(FilterWisata f) async =>
      (await repo.cari(f)).map((w) => w.nama).toList();

  test('pencarian tidak membedakan huruf besar/kecil', () async {
    expect(await nama(const FilterWisata(kataKunci: 'RAJA')), ['Raja Ampat']);
  });

  test('pencarian berdasarkan lokasi', () async {
    final hasil = await nama(const FilterWisata(kataKunci: 'jawa timur'));
    expect(
      hasil,
      containsAll(['TN Bromo Tengger Semeru', 'Air Terjun Tumpak Sewu']),
    );
  });

  test('pencarian berdasarkan nama kategori ("air terjun")', () async {
    expect(await nama(const FilterWisata(kataKunci: 'air terjun')), [
      'Air Terjun Tumpak Sewu',
    ]);
  });

  test('kata kunci yang tidak ada -> hasil kosong', () async {
    expect(await nama(const FilterWisata(kataKunci: 'zzzz')), isEmpty);
  });

  test('setiap subkategori Alam punya hasil', () async {
    for (final sub in [11, 12, 13, 14, 15]) {
      final hasil = await repo.cari(
        FilterWisata(kategoriId: 1, subkategoriId: sub),
      );
      expect(hasil, isNotEmpty, reason: 'subkategori $sub kosong');
      expect(hasil.every((w) => w.subkategoriId == sub), isTrue);
    }
  });

  test('kategori Pantai hanya berisi wisata pantai', () async {
    final hasil = await repo.cari(const FilterWisata(kategoriId: 2));
    expect(hasil.map((w) => w.kategoriId).toSet(), {2});
  });

  test('label Budaya (pintasan Beranda) menemukan Borobudur', () async {
    expect(
      await nama(const FilterWisata(label: 'Budaya')),
      contains('Candi Borobudur'),
    );
  });

  test('filter lokasi', () async {
    final hasil = await repo.cari(const FilterWisata(lokasi: 'Bali'));
    expect(hasil.map((w) => w.lokasi).toSet(), {'Bali'});
  });

  test('urutan harga terendah & tertinggi', () async {
    final naik = await repo.cari(
      const FilterWisata(urutan: UrutanWisata.hargaTerendah),
    );
    final harga = naik.map((w) => w.hargaMulai).toList();
    expect(harga, [...harga]..sort());

    final turun = await repo.cari(
      const FilterWisata(urutan: UrutanWisata.hargaTertinggi),
    );
    expect(turun.first.hargaMulai, harga.last);
  });

  test('urutan rating tertinggi & populer', () async {
    final rating = await repo.cari(
      const FilterWisata(urutan: UrutanWisata.ratingTertinggi),
    );
    for (var i = 1; i < rating.length; i++) {
      expect(rating[i - 1].rating >= rating[i].rating, isTrue);
    }
    final populer = await repo.cari(const FilterWisata());
    for (var i = 1; i < populer.length; i++) {
      expect(populer[i - 1].jumlahUlasan >= populer[i].jumlahUlasan, isTrue);
    }
  });

  test('pintasan Beranda berisi 6 kategori sesuai instruksi', () async {
    final p = await repo.ambilPintasanKategori();
    expect(p.map((k) => k.nama), [
      'Alam',
      'Pantai',
      'Gunung',
      'Kuliner',
      'Budaya',
      'Air Terjun',
    ]);
  });
}
