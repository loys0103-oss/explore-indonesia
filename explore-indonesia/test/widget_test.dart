// Tes sederhana: memastikan aplikasi bisa dibuka dan komponen dasar tampil.
//
// Jalankan dengan perintah: flutter test

import 'package:explore_indonesia/data/wisata_repository.dart';
import 'package:explore_indonesia/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Format rupiah sesuai gaya Indonesia', () {
    expect(Format.rupiah(350000), 'Rp 350.000');
  });

  test('Repository mengembalikan wisata populer', () async {
    final daftar = await WisataRepository().ambilPopuler();
    expect(daftar, isNotEmpty);
  });

  test('Subkategori Alam berisi 5 pilihan', () async {
    final sub = await WisataRepository().ambilSubkategori(1);
    expect(sub.map((k) => k.nama), [
      'Gunung',
      'Air Terjun',
      'Danau',
      'Hutan',
      'Bukit',
    ]);
  });
}
