import '../models/makanan_khas.dart';
import 'data_kuliner.dart';

/// "Petugas" data makanan khas (halaman Jelajah > Kuliner).
///
/// Pencarian berjalan dalam Bahasa Indonesia DAN English (nama, asal
/// daerah, deskripsi, dan nama kategori), apa pun bahasa aplikasi.
class KulinerRepository {
  static const _jedaJaringan = Duration(milliseconds: 300);

  /// Nama kategori dalam dua bahasa (dipakai pencarian & tampilan).
  static const namaKategori = {
    KategoriKuliner.makananPokok: ('Makanan Pokok', 'Staple Food'),
    KategoriKuliner.berkuah: ('Hidangan Berkuah', 'Soup Dishes'),
    KategoriKuliner.hidanganIkan: ('Hidangan Ikan', 'Fish Dishes'),
    KategoriKuliner.nasiKetupat: ('Nasi & Ketupat', 'Rice & Rice Cakes'),
  };

  Future<List<MakananKhas>> cari({
    String kataKunci = '',
    KategoriKuliner? kategori,
  }) async {
    // TODO: ganti dengan API Laravel
    await Future.delayed(_jedaJaringan);
    final kunci = kataKunci.trim().toLowerCase();
    return DataKuliner.makanan.where((m) {
      if (kategori != null && m.kategori != kategori) return false;
      if (kunci.isEmpty) return true;
      final (katId, katEn) = namaKategori[m.kategori]!;
      return [
        m.nama,
        m.asalDaerah,
        ?m.asalDaerahEn,
        m.deskripsi,
        ?m.deskripsiEn,
        katId,
        katEn,
      ].any((t) => t.toLowerCase().contains(kunci));
    }).toList();
  }
}
