import '../models/makanan_khas.dart';

/// Dataset LOKAL makanan khas untuk halaman Kuliner (Jelajah > Kuliner).
///
/// Isinya pengetahuan umum tentang hidangan daerah (nama, asal daerah,
/// gambaran singkat). TIDAK ada harga atau alamat tempat makan, karena
/// data tersebut membutuhkan sumber resmi.
/// Foto memakai aset yang sudah ada (sumber: assets/images/contoh/SUMBER_FOTO.md).
/// wisataId = destinasi contoh terdekat (1 Raja Ampat, 2 Bromo,
/// 3 Borobudur, 4 Labuan Bajo, 5 Danau Toba).
// TODO: ganti dengan API Laravel
class DataKuliner {
  DataKuliner._();

  static const List<MakananKhas> makanan = [
    MakananKhas(
      id: 1,
      nama: 'Papeda',
      asalDaerah: 'Papua & Maluku',
      asalDaerahEn: 'Papua & Maluku',
      deskripsi:
          'Bubur sagu kental berwarna bening yang biasa disantap bersama '
          'ikan kuah kuning.',
      deskripsiEn:
          'A thick, clear sago porridge usually eaten with yellow fish soup.',
      kategori: KategoriKuliner.makananPokok,
      foto: 'assets/images/contoh/kuliner_papeda.jpg',
      wisataId: 1,
    ),
    MakananKhas(
      id: 2,
      nama: 'Nasi Jagung',
      asalDaerah: 'Jawa Timur',
      asalDaerahEn: 'East Java',
      deskripsi:
          'Nasi dari jagung giling yang dikukus, biasa disajikan dengan '
          'sayur, ikan asin, dan sambal.',
      deskripsiEn:
          'Steamed ground corn served like rice, usually with vegetables, '
          'salted fish, and chili sauce.',
      kategori: KategoriKuliner.makananPokok,
      foto: 'assets/images/contoh/kuliner_nasi_jagung.jpg',
      wisataId: 2,
    ),
    MakananKhas(
      id: 3,
      nama: 'Bakso Malang',
      asalDaerah: 'Jawa Timur',
      asalDaerahEn: 'East Java',
      deskripsi:
          'Bola daging sapi dalam kuah kaldu hangat, sering dilengkapi '
          'siomay, tahu, dan pangsit goreng.',
      deskripsiEn:
          'Beef meatballs in warm broth, often served with siomay, tofu, and '
          'fried dumplings.',
      kategori: KategoriKuliner.berkuah,
      foto: 'assets/images/contoh/kuliner_bakso.jpg',
      wisataId: 2,
    ),
    MakananKhas(
      id: 4,
      nama: 'Kupat Tahu Magelang',
      asalDaerah: 'Jawa Tengah',
      asalDaerahEn: 'Central Java',
      deskripsi:
          'Ketupat, tahu goreng, kol, dan tauge yang disiram kuah kecap '
          'manis dengan bumbu kacang.',
      deskripsiEn:
          'Rice cake, fried tofu, cabbage, and bean sprouts topped with sweet '
          'soy sauce and peanut seasoning.',
      kategori: KategoriKuliner.nasiKetupat,
      foto: 'assets/images/contoh/kuliner_kupat_tahu.jpg',
      wisataId: 3,
    ),
    MakananKhas(
      id: 5,
      nama: 'Nasi Goreng Magelangan',
      asalDaerah: 'Jawa Tengah',
      asalDaerahEn: 'Central Java',
      deskripsi: 'Nasi goreng yang dimasak bersama mi dalam satu wajan.',
      deskripsiEn: 'Fried rice cooked together with noodles in one wok.',
      kategori: KategoriKuliner.nasiKetupat,
      foto: 'assets/images/contoh/kuliner_magelangan.jpg',
      wisataId: 3,
    ),
    MakananKhas(
      id: 6,
      nama: 'Ikan Bakar',
      asalDaerah: 'Daerah pesisir Indonesia',
      asalDaerahEn: 'Coastal regions of Indonesia',
      deskripsi:
          'Ikan segar yang dibakar dengan bumbu, biasa disajikan dengan '
          'sambal dan nasi.',
      deskripsiEn:
          'Fresh fish grilled with spices, usually served with chili sauce '
          'and rice.',
      kategori: KategoriKuliner.hidanganIkan,
      foto: 'assets/images/contoh/kuliner_ikan_bakar.jpg',
      wisataId: 4,
    ),
    MakananKhas(
      id: 7,
      nama: 'Arsik Ikan Mas',
      asalDaerah: 'Sumatera Utara',
      asalDaerahEn: 'North Sumatra',
      deskripsi:
          'Ikan mas khas Batak yang dimasak dengan bumbu kuning dan '
          'andaliman.',
      deskripsiEn:
          'A Batak carp dish cooked with yellow spices and andaliman pepper.',
      kategori: KategoriKuliner.hidanganIkan,
      foto: 'assets/images/contoh/kuliner_arsik.jpg',
      wisataId: 5,
    ),
  ];
}
