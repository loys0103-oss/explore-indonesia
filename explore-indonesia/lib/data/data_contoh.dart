import '../models/favorit.dart';
import '../models/kategori.dart';
import '../models/pengguna.dart';
import '../models/wisata.dart';

/// Pasangan "data pengguna + kata sandi" khusus untuk login lokal sementara.
/// Di aplikasi sungguhan, kata sandi hanya disimpan (dalam bentuk acak/hash)
/// di server Laravel, tidak pernah di dalam aplikasi.
class AkunContoh {
  const AkunContoh({required this.pengguna, required this.kataSandi});
  final Pengguna pengguna;
  final String kataSandi;
}

/// ============================================================
///  DATA CONTOH SEMENTARA
/// ============================================================
/// Semua data palsu aplikasi HANYA boleh ada di file ini.
/// Halaman (screens) tidak boleh mengambil data dari sini secara langsung,
/// melainkan lewat repository (misal WisataRepository).
///
/// Nanti, setelah API Laravel siap, isi file ini tidak dipakai lagi.
/// Data contoh akan ditambah sedikit demi sedikit di tahap berikutnya.
class DataContoh {
  // TODO: ganti dengan API Laravel
  // Akun contoh untuk mencoba Login selama server belum ada.
  // Email: sarah.amanda@email.com | Kata sandi: jelajah123
  static const List<AkunContoh> akun = [
    AkunContoh(
      pengguna: Pengguna(
        id: 1,
        nama: 'Sarah Amanda',
        email: 'sarah.amanda@email.com',
        telepon: '081234567890',
      ),
      kataSandi: 'jelajah123',
    ),
  ];

  // TODO: ganti dengan API Laravel
  // Wisata favorit milik akun contoh (tabel favorit).
  static final List<Favorit> favorit = [
    Favorit(id: 1, userId: 1, wisataId: 1, dibuatPada: DateTime(2025, 5, 1)),
    Favorit(id: 2, userId: 1, wisataId: 2, dibuatPada: DateTime(2025, 5, 3)),
  ];

  // TODO: ganti dengan API Laravel
  static const List<Kategori> kategori = [
    // Kategori utama
    Kategori(id: 1, nama: 'Alam', slug: 'alam'),
    Kategori(id: 2, nama: 'Pantai', slug: 'pantai'),
    Kategori(id: 3, nama: 'Kuliner', slug: 'kuliner'),
    // Subkategori Alam (parentId = 1)
    Kategori(id: 11, nama: 'Gunung', slug: 'gunung', parentId: 1),
    Kategori(id: 12, nama: 'Air Terjun', slug: 'air-terjun', parentId: 1),
    Kategori(id: 13, nama: 'Danau', slug: 'danau', parentId: 1),
    Kategori(id: 14, nama: 'Hutan', slug: 'hutan', parentId: 1),
    Kategori(id: 15, nama: 'Bukit', slug: 'bukit', parentId: 1),
  ];

  // TODO: ganti dengan API Laravel
  static final List<Wisata> wisata = [
    Wisata(
      id: 1,
      kategoriId: 2, // Pantai
      nama: 'Raja Ampat',
      lokasi: 'Papua Barat',
      alamat: 'Waisai, Kepulauan Raja Ampat, Papua Barat Daya',
      ringkasan: 'Kepulauan Karst Tropis',
      deskripsi:
          'Kepulauan karang eksotis dengan biodiversitas laut terbaik di dunia '
          'dan laguna pirus yang mempesona.',
      hargaMulai: 350000,
      jamOperasional: '06.00 - 18.00 WIT',
      latitude: -0.2346,
      longitude: 130.5079,
      rating: 4.9,
      jumlahUlasan: 1240,
      fotoUtama: 'assets/images/contoh/raja_ampat.jpg',
      label: ['Bahari', 'UNESCO'],
      populer: true,
      dibuatPada: DateTime(2025, 1, 10),
    ),
    Wisata(
      id: 2,
      kategoriId: 1, // Alam
      subkategoriId: 11, // Gunung
      nama: 'TN Bromo Tengger Semeru',
      lokasi: 'Jawa Timur',
      alamat: 'Probolinggo, Pasuruan, Malang & Lumajang, Jawa Timur',
      ringkasan: 'Kaldera Vulkanik Aktif',
      deskripsi:
          'Pemandangan kaldera kawah spektakuler dan golden sunrise magis '
          'di atas lautan pasir vulkanik.',
      hargaMulai: 75000,
      jamOperasional: '24 Jam',
      latitude: -7.9425,
      longitude: 112.9530,
      rating: 4.9,
      jumlahUlasan: 2150,
      fotoUtama: 'assets/images/contoh/bromo.jpg',
      label: ['Gunung', 'Petualangan'],
      populer: true,
      dibuatPada: DateTime(2025, 2, 1),
    ),
    Wisata(
      id: 3,
      kategoriId: 1, // Alam (tanpa subkategori; ditemukan lewat label Budaya)
      nama: 'Candi Borobudur',
      lokasi: 'Jawa Tengah',
      alamat: 'Jl. Badrawati, Borobudur, Magelang, Jawa Tengah 56553',
      ringkasan: 'Candi Buddha Terbesar',
      deskripsi:
          'Candi Buddha terbesar di dunia peninggalan Dinasti Syailendra '
          'dengan ribuan relief dinding bersejarah.',
      hargaMulai: 50000,
      jamOperasional: '06.30 - 17.00 WIB',
      latitude: -7.6079,
      longitude: 110.2038,
      rating: 4.8,
      jumlahUlasan: 3420,
      fotoUtama: 'assets/images/contoh/borobudur.jpg',
      label: ['Budaya', 'Cagar Budaya'],
      populer: true,
      dibuatPada: DateTime(2025, 3, 5),
    ),
    Wisata(
      id: 4,
      kategoriId: 2, // Pantai
      nama: 'Labuan Bajo & P. Padar',
      lokasi: 'Nusa Tenggara Timur',
      alamat: 'Kecamatan Komodo, Kabupaten Manggarai Barat, NTT',
      ringkasan: 'Habitat Komodo & Savana',
      deskripsi:
          'Gugusan pulau eksotis habitat satwa komodo, perbukitan savana '
          'ikonis, dan keajaiban pantai merah muda.',
      hargaMulai: 450000,
      jamOperasional: '06.00 - 18.00 WITA',
      latitude: -8.4966,
      longitude: 119.8877,
      rating: 5.0,
      jumlahUlasan: 980,
      fotoUtama: 'assets/images/contoh/labuan_bajo.jpg',
      label: ['Safari', 'Bahari'],
      populer: true,
      dibuatPada: DateTime(2025, 4, 20),
    ),
    Wisata(
      id: 5,
      kategoriId: 1, // Alam
      subkategoriId: 13, // Danau
      nama: 'Danau Toba & Samosir',
      lokasi: 'Sumatera Utara',
      alamat: 'Kabupaten Samosir, Sumatera Utara',
      ringkasan: 'Danau Vulkanik Terbesar',
      deskripsi:
          'Danau vulkanik terbesar di Asia Tenggara dengan Pulau Samosir '
          'dan budaya Batak di tengahnya.',
      hargaMulai: 25000,
      jamOperasional: '24 Jam',
      latitude: 2.6845,
      longitude: 98.8756,
      rating: 4.8,
      jumlahUlasan: 850,
      fotoUtama: 'assets/images/contoh/danau_toba.jpg',
      label: ['Danau', 'Budaya'],
      populer: true,
      dibuatPada: DateTime(2025, 5, 2),
    ),
    // ---- Tambahan Tahap 3: agar setiap subkategori Alam punya data ----
    Wisata(
      id: 6,
      kategoriId: 1, // Alam
      subkategoriId: 12, // Air Terjun
      nama: 'Air Terjun Tumpak Sewu',
      lokasi: 'Jawa Timur',
      alamat: 'Sidomulyo, Pronojiwo, Kabupaten Lumajang, Jawa Timur',
      ringkasan: 'Tirai Air Seribu',
      deskripsi:
          'Air terjun bertingkat berbentuk tirai setengah lingkaran dengan '
          'latar Gunung Semeru, dikelilingi tebing hijau yang rimbun.',
      hargaMulai: 20000,
      jamOperasional: '07.00 - 16.00 WIB',
      latitude: -8.2306,
      longitude: 112.9177,
      rating: 4.8,
      jumlahUlasan: 1310,
      fotoUtama: 'assets/images/contoh/tumpak_sewu.jpg',
      label: ['Air Terjun', 'Petualangan'],
      dibuatPada: DateTime(2025, 6, 10),
    ),
    Wisata(
      id: 7,
      kategoriId: 1, // Alam
      subkategoriId: 14, // Hutan
      nama: 'Hutan Pinus Mangunan',
      lokasi: 'DI Yogyakarta',
      alamat: 'Mangunan, Dlingo, Kabupaten Bantul, DI Yogyakarta',
      ringkasan: 'Hutan Pinus Sejuk',
      deskripsi:
          'Hamparan pohon pinus yang menjulang tinggi, cocok untuk berjalan '
          'santai, berfoto, dan menikmati udara sejuk perbukitan Bantul.',
      hargaMulai: 5000,
      jamOperasional: '06.00 - 17.00 WIB',
      latitude: -7.9297,
      longitude: 110.4317,
      rating: 4.6,
      jumlahUlasan: 2780,
      fotoUtama: 'assets/images/contoh/hutan_pinus_mangunan.jpg',
      label: ['Hutan', 'Keluarga'],
      dibuatPada: DateTime(2025, 6, 18),
    ),
    Wisata(
      id: 8,
      kategoriId: 1, // Alam
      subkategoriId: 15, // Bukit
      nama: 'Bukit Sikunir',
      lokasi: 'Jawa Tengah',
      alamat: 'Desa Sembungan, Kejajar, Kabupaten Wonosobo, Jawa Tengah',
      ringkasan: 'Golden Sunrise Dieng',
      deskripsi:
          'Bukit di Dataran Tinggi Dieng dengan pemandangan matahari terbit '
          'dan deretan gunung Sindoro, Sumbing, serta Merapi di kejauhan.',
      hargaMulai: 15000,
      jamOperasional: '03.00 - 17.00 WIB',
      latitude: -7.2366,
      longitude: 109.9254,
      rating: 4.7,
      jumlahUlasan: 1650,
      fotoUtama: 'assets/images/contoh/bukit_sikunir.jpg',
      label: ['Bukit', 'Sunrise'],
      dibuatPada: DateTime(2025, 7, 1),
    ),
    Wisata(
      id: 9,
      kategoriId: 1, // Alam
      subkategoriId: 11, // Gunung
      nama: 'Gunung Rinjani',
      lokasi: 'Nusa Tenggara Barat',
      alamat: 'Taman Nasional Gunung Rinjani, Lombok, Nusa Tenggara Barat',
      ringkasan: 'Pendakian Danau Segara Anak',
      deskripsi:
          'Gunung berapi tertinggi kedua di Indonesia dengan jalur pendakian '
          'Sembalun yang berpadang savana dan Danau Segara Anak di kalderanya.',
      hargaMulai: 150000,
      jamOperasional: 'Pendakian 06.00 - 15.00 WITA',
      latitude: -8.4113,
      longitude: 116.4573,
      rating: 4.9,
      jumlahUlasan: 1120,
      fotoUtama: 'assets/images/contoh/gunung_rinjani.jpg',
      label: ['Gunung', 'Petualangan'],
      dibuatPada: DateTime(2025, 7, 15),
    ),
    Wisata(
      id: 10,
      kategoriId: 2, // Pantai
      nama: 'Pantai Kelingking',
      lokasi: 'Bali',
      alamat: 'Bunga Mekar, Nusa Penida, Kabupaten Klungkung, Bali',
      ringkasan: 'Tebing T-Rex Nusa Penida',
      deskripsi:
          'Tebing karang berbentuk kepala dinosaurus dengan pasir putih dan '
          'laut biru toska yang menjadi ikon Nusa Penida.',
      hargaMulai: 25000,
      jamOperasional: '06.00 - 18.00 WITA',
      latitude: -8.7509,
      longitude: 115.4747,
      rating: 4.8,
      jumlahUlasan: 3050,
      fotoUtama: 'assets/images/contoh/pantai_kelingking.jpg',
      label: ['Pantai', 'Bahari'],
      dibuatPada: DateTime(2025, 8, 2),
    ),
  ];
}
