/// Cara mengurutkan daftar wisata di halaman Jelajah.
enum UrutanWisata {
  populer('Paling Populer'), // ulasan terbanyak
  ratingTertinggi('Rating Tertinggi'),
  hargaTerendah('Harga Terendah'),
  hargaTertinggi('Harga Tertinggi');

  const UrutanWisata(this.label);
  final String label;
}

/// "Formulir pencarian" wisata: semua saringan yang dipilih pengguna.
///
/// Perumpamaan: seperti kertas pesanan di rumah makan. Pengguna mencentang
/// pilihan (kategori, lokasi, urutan), lalu kertas ini diserahkan ke
/// WisataRepository yang mencarikan hasilnya.
///
/// Nilai null artinya "tidak disaring" (semua ikut).
class FilterWisata {
  const FilterWisata({
    this.kataKunci = '',
    this.kategoriId,
    this.subkategoriId,
    this.label,
    this.lokasi,
    this.urutan = UrutanWisata.populer,
  });

  final String kataKunci; // nama, lokasi, atau nama kategori
  final int? kategoriId; // Alam / Pantai / Kuliner
  final int? subkategoriId; // Gunung / Air Terjun / Danau / Hutan / Bukit
  final String? label; // label wisata, misal "Budaya"
  final String? lokasi; // provinsi, misal "Jawa Timur"
  final UrutanWisata urutan;

  /// Jumlah saringan tambahan yang aktif (untuk angka di tombol filter).
  int get jumlahFilterTambahan =>
      (lokasi != null ? 1 : 0) +
      (urutan != UrutanWisata.populer ? 1 : 0) +
      (label != null ? 1 : 0);

  /// Membuat salinan dengan sebagian isian diganti.
  /// Untuk mengosongkan isian yang boleh null, pakai parameter hapusXxx.
  FilterWisata copyWith({
    String? kataKunci,
    int? kategoriId,
    int? subkategoriId,
    String? label,
    String? lokasi,
    UrutanWisata? urutan,
    bool hapusKategori = false,
    bool hapusSubkategori = false,
    bool hapusLabel = false,
    bool hapusLokasi = false,
  }) {
    return FilterWisata(
      kataKunci: kataKunci ?? this.kataKunci,
      kategoriId: hapusKategori ? null : (kategoriId ?? this.kategoriId),
      subkategoriId: hapusSubkategori
          ? null
          : (subkategoriId ?? this.subkategoriId),
      label: hapusLabel ? null : (label ?? this.label),
      lokasi: hapusLokasi ? null : (lokasi ?? this.lokasi),
      urutan: urutan ?? this.urutan,
    );
  }
}

/// Satu tombol kategori di Beranda (Alam, Pantai, Gunung, Kuliner, ...).
///
/// Tombol ini tidak selalu sama dengan tabel kategori: "Gunung" adalah
/// subkategori Alam, dan "Budaya" adalah label. Karena itu setiap tombol
/// menyimpan [filter] yang akan dipakai saat membuka halaman Jelajah.
class PintasanKategori {
  const PintasanKategori({
    required this.nama,
    required this.ikon,
    required this.filter,
  });

  final String nama;
  final String ikon; // kunci ikon, diubah menjadi gambar ikon oleh tampilan
  final FilterWisata filter;
}
