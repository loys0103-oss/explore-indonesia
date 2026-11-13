import '../models/kategori.dart';
import '../models/wisata.dart';

/// Nama kategori yang paling spesifik untuk sebuah wisata.
/// Contoh: Bromo (Alam > Gunung) -> "Gunung"; Raja Ampat (Pantai) -> "Pantai".
///
/// [peta] = kumpulan kategori berdasarkan id, dari
/// `WisataRepository().ambilSemuaKategori()`.
String namaKategoriWisata(Wisata w, Map<int, Kategori> peta) {
  final sub = w.subkategoriId == null ? null : peta[w.subkategoriId];
  return sub?.nama ?? peta[w.kategoriId]?.nama ?? 'Wisata';
}

/// Mengubah daftar kategori menjadi peta id -> kategori.
Map<int, Kategori> petaKategori(List<Kategori> daftar) => {
  for (final k in daftar) k.id: k,
};
