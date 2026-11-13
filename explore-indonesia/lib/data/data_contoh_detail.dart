import '../models/aktivitas.dart';
import '../models/fasilitas.dart';
import '../models/foto_wisata.dart';
import '../models/kuliner.dart';
import '../models/metode_pembayaran.dart';
import '../models/tiket.dart';
import '../models/ulasan.dart';

/// ============================================================
///  DATA CONTOH SEMENTARA — DETAIL WISATA & PEMBAYARAN
/// ============================================================
/// Lanjutan dari data_contoh.dart (dipisah supaya file tidak terlalu
/// panjang). Halaman tidak boleh membaca file ini langsung; selalu lewat
/// repository. Semua isi di sini diganti API Laravel nanti.
class DataContohDetail {
  DataContohDetail._();

  static const _foto = 'assets/images/contoh';

  // TODO: ganti dengan API Laravel
  // Jenis tiket per wisata. Anak-anak = setengah harga dewasa.
  static final List<Tiket> tiket = [
    ..._tiketStandar(1, 350000, hargaWna: 700000), // Raja Ampat
    ..._tiketStandar(2, 75000, hargaWna: 255000), // Bromo
    ..._tiketStandar(3, 50000, hargaWna: 455000), // Borobudur
    ..._tiketStandar(4, 450000, hargaWna: 900000), // Labuan Bajo
    ..._tiketStandar(5, 25000), // Danau Toba
    ..._tiketStandar(6, 20000), // Tumpak Sewu
    ..._tiketStandar(7, 5000), // Hutan Pinus Mangunan
    ..._tiketStandar(8, 15000), // Bukit Sikunir
    ..._tiketStandar(9, 150000, hargaWna: 300000), // Rinjani
    ..._tiketStandar(10, 25000), // Pantai Kelingking
  ];

  static List<Tiket> _tiketStandar(
    int wisataId,
    int hargaDewasa, {
    int? hargaWna,
  }) => [
    Tiket(
      id: wisataId * 10 + 1,
      wisataId: wisataId,
      jenis: 'Dewasa',
      keterangan: 'Usia 12 tahun ke atas',
      harga: hargaDewasa,
    ),
    Tiket(
      id: wisataId * 10 + 2,
      wisataId: wisataId,
      jenis: 'Anak-anak',
      keterangan: 'Usia 3 - 11 tahun',
      harga: hargaDewasa ~/ 2,
    ),
    if (hargaWna != null)
      Tiket(
        id: wisataId * 10 + 3,
        wisataId: wisataId,
        jenis: 'Wisatawan Mancanegara',
        keterangan: 'Wajib menunjukkan paspor',
        harga: hargaWna,
        maksPerPesanan: 5,
      ),
  ];

  // TODO: ganti dengan API Laravel
  static const List<FotoWisata> fotoWisata = [
    FotoWisata(id: 1, wisataId: 1, url: '$_foto/galeri_raja_ampat_2.jpg'),
    FotoWisata(id: 2, wisataId: 2, url: '$_foto/galeri_bromo_2.jpg'),
    FotoWisata(id: 3, wisataId: 3, url: '$_foto/galeri_borobudur_2.jpg'),
    FotoWisata(id: 4, wisataId: 4, url: '$_foto/galeri_labuan_bajo_2.jpg'),
    FotoWisata(id: 5, wisataId: 5, url: '$_foto/galeri_danau_toba_2.jpg'),
  ];

  // TODO: ganti dengan API Laravel
  // ikon = kunci ikon (lihat halaman detail), bukan nama file gambar.
  static final List<Fasilitas> fasilitas = [
    for (final id in [1, 4])
      ..._fasilitas(id, [
        ('dermaga', 'Dermaga Kapal', 'Speedboat & kapal wisata'),
        ('pemandu', 'Pemandu Lokal', 'Berlisensi & berbahasa Inggris'),
        ('toilet', 'Toilet & Bilas', 'Di dermaga utama'),
        ('p3k', 'Pos Kesehatan', 'Pertolongan pertama'),
      ]),
    for (final id in [2, 9])
      ..._fasilitas(id, [
        ('parkir', 'Area Parkir', 'Mobil, motor & jip'),
        ('pemandu', 'Penyewaan Jip 4x4', 'Paket sunrise tersedia'),
        ('toilet', 'Toilet Umum', 'Di pos masuk'),
        ('p3k', 'Pos SAR', 'Siaga 24 jam'),
      ]),
    for (final id in [3, 5, 6, 7, 8, 10])
      ..._fasilitas(id, [
        ('parkir', 'Area Parkir Luas', 'Bus, mobil & motor'),
        ('toilet', 'Toilet & Difabel', 'Ramah kursi roda'),
        ('musala', 'Musala', 'Dekat pintu masuk'),
        ('makan', 'Area Kuliner', 'Warung & oleh-oleh'),
      ]),
  ];

  static List<Fasilitas> _fasilitas(
    int wisataId,
    List<(String, String, String)> isi,
  ) => [
    for (var i = 0; i < isi.length; i++)
      Fasilitas(
        id: wisataId * 10 + i,
        wisataId: wisataId,
        ikon: isi[i].$1,
        nama: isi[i].$2,
        keterangan: isi[i].$3,
      ),
  ];

  // TODO: ganti dengan API Laravel
  // Hanya aktivitas yang TERSEDIA di lokasi masing-masing.
  static const List<Aktivitas> aktivitas = [
    Aktivitas(
      id: 1,
      wisataId: 1,
      nama: 'Snorkeling Terumbu Karang',
      deskripsi: 'Melihat ikan karang dan pari manta di perairan jernih.',
      foto: '$_foto/raja_ampat.jpg',
      durasi: '3 Jam',
    ),
    Aktivitas(
      id: 2,
      wisataId: 1,
      nama: 'Mendaki Puncak Wayag',
      deskripsi: 'Pendakian singkat untuk panorama gugusan pulau karst.',
      foto: '$_foto/galeri_raja_ampat_2.jpg',
      durasi: '2 Jam',
    ),
    Aktivitas(
      id: 3,
      wisataId: 2,
      nama: 'Sunrise Penanjakan',
      deskripsi: 'Menyaksikan matahari terbit di atas kaldera Bromo.',
      foto: '$_foto/bromo.jpg',
      durasi: '3 Jam',
    ),
    Aktivitas(
      id: 4,
      wisataId: 2,
      nama: 'Trekking Kawah Bromo',
      deskripsi: 'Berjalan melintasi lautan pasir hingga bibir kawah aktif.',
      foto: '$_foto/galeri_bromo_2.jpg',
      durasi: '2 Jam',
    ),
    Aktivitas(
      id: 5,
      wisataId: 3,
      nama: 'Tur Relief Candi',
      deskripsi: 'Menyusuri relief kisah Buddha bersama pemandu.',
      foto: '$_foto/borobudur.jpg',
      durasi: '2 Jam',
    ),
    Aktivitas(
      id: 6,
      wisataId: 3,
      nama: 'Sunrise di Stupa Puncak',
      deskripsi: 'Menikmati fajar di antara stupa berterawang.',
      foto: '$_foto/galeri_borobudur_2.jpg',
      durasi: '1,5 Jam',
    ),
    Aktivitas(
      id: 7,
      wisataId: 4,
      nama: 'Trekking Puncak Padar',
      deskripsi: 'Pendakian ke bukit dengan pemandangan tiga teluk.',
      foto: '$_foto/labuan_bajo.jpg',
      durasi: '1 Jam',
    ),
    Aktivitas(
      id: 8,
      wisataId: 4,
      nama: 'Island Hopping Komodo',
      deskripsi: 'Berkeliling pulau, Pink Beach, dan melihat satwa komodo.',
      foto: '$_foto/galeri_labuan_bajo_2.jpg',
      durasi: '1 Hari',
    ),
    Aktivitas(
      id: 9,
      wisataId: 5,
      nama: 'Menyeberang ke Samosir',
      deskripsi: 'Naik kapal ke Pulau Samosir dan desa adat Batak.',
      foto: '$_foto/danau_toba.jpg',
      durasi: '4 Jam',
    ),
    Aktivitas(
      id: 10,
      wisataId: 5,
      nama: 'Menikmati Panorama Bukit',
      deskripsi: 'Melihat hamparan danau dari ketinggian.',
      foto: '$_foto/galeri_danau_toba_2.jpg',
      durasi: '2 Jam',
    ),
  ];

  // TODO: ganti dengan API Laravel
  // Kuliner di sekitar wisata (hanya informasi, bukan pesan makanan).
  static const List<Kuliner> kuliner = [
    Kuliner(
      id: 1,
      wisataId: 2,
      nama: 'Bakso Hangat Bromo',
      foto: '$_foto/kuliner_bakso.jpg',
      lokasi: 'Desa Ngadisari, Sukapura',
      jarakKm: 1.8,
      deskripsi: 'Bakso kuah panas yang pas untuk udara dingin pegunungan.',
      hargaMin: 15000,
      hargaMaks: 35000,
      jamBuka: '05.00 - 21.00 WIB',
      rating: 4.6,
      jumlahUlasan: 820,
      label: ['Masakan Jawa', 'Halal'],
      menuRekomendasi: [
        MenuKuliner(nama: 'Bakso Urat Jumbo', harga: 25000),
        MenuKuliner(nama: 'Wedang Jahe', harga: 8000),
      ],
    ),
    Kuliner(
      id: 2,
      wisataId: 2,
      nama: 'Warung Tengger Asli',
      foto: '$_foto/kuliner_nasi_jagung.jpg',
      lokasi: 'Cemoro Lawang, Probolinggo',
      jarakKm: 3.2,
      deskripsi: 'Masakan rumahan suku Tengger dengan nasi jagung khas.',
      hargaMin: 15000,
      hargaMaks: 40000,
      jamBuka: '06.00 - 20.00 WIB',
      rating: 4.7,
      jumlahUlasan: 640,
      label: ['Masakan Tengger'],
      menuRekomendasi: [
        MenuKuliner(nama: 'Nasi Jagung Lauk Ikan Asin', harga: 20000),
        MenuKuliner(nama: 'Kentang Goreng Tengger', harga: 15000),
      ],
    ),
    Kuliner(
      id: 3,
      wisataId: 1,
      nama: 'Papeda & Ikan Kuah Kuning',
      foto: '$_foto/kuliner_papeda.jpg',
      lokasi: 'Waisai, Raja Ampat',
      jarakKm: 2.5,
      deskripsi: 'Bubur sagu khas Papua dengan ikan segar berkuah kuning.',
      hargaMin: 35000,
      hargaMaks: 75000,
      jamBuka: '09.00 - 21.00 WIT',
      rating: 4.8,
      jumlahUlasan: 410,
      label: ['Khas Papua'],
      menuRekomendasi: [
        MenuKuliner(nama: 'Papeda Ikan Kuah Kuning', harga: 55000),
        MenuKuliner(nama: 'Ikan Bakar Rica', harga: 65000),
      ],
    ),
    Kuliner(
      id: 4,
      wisataId: 3,
      nama: 'Kupat Tahu Magelang',
      foto: '$_foto/kuliner_kupat_tahu.jpg',
      lokasi: 'Borobudur, Magelang',
      jarakKm: 1.5,
      deskripsi: 'Ketupat, tahu goreng, dan kol dengan kuah kacang manis.',
      hargaMin: 12000,
      hargaMaks: 25000,
      jamBuka: '07.00 - 17.00 WIB',
      rating: 4.6,
      jumlahUlasan: 930,
      label: ['Khas Magelang', 'Halal'],
      menuRekomendasi: [
        MenuKuliner(nama: 'Kupat Tahu Telur', harga: 18000),
        MenuKuliner(nama: 'Es Dawet', harga: 8000),
      ],
    ),
    Kuliner(
      id: 5,
      wisataId: 3,
      nama: 'Nasi Goreng Magelangan',
      foto: '$_foto/kuliner_magelangan.jpg',
      lokasi: 'Mungkid, Magelang',
      jarakKm: 4.1,
      deskripsi: 'Nasi goreng bercampur mi, cita rasa khas Magelang.',
      hargaMin: 15000,
      hargaMaks: 30000,
      jamBuka: '16.00 - 23.00 WIB',
      rating: 4.5,
      jumlahUlasan: 520,
      label: ['Khas Magelang'],
      menuRekomendasi: [
        MenuKuliner(nama: 'Magelangan Spesial', harga: 22000),
        MenuKuliner(nama: 'Teh Poci', harga: 7000),
      ],
    ),
    Kuliner(
      id: 6,
      wisataId: 4,
      nama: 'Seafood Bakar Kampung Ujung',
      foto: '$_foto/kuliner_ikan_bakar.jpg',
      lokasi: 'Kampung Ujung, Labuan Bajo',
      jarakKm: 0.8,
      deskripsi: 'Pasar malam tepi pantai dengan ikan dan cumi bakar segar.',
      hargaMin: 50000,
      hargaMaks: 150000,
      jamBuka: '17.00 - 23.00 WITA',
      rating: 4.6,
      jumlahUlasan: 1150,
      label: ['Seafood'],
      menuRekomendasi: [
        MenuKuliner(nama: 'Ikan Kakap Bakar', harga: 90000),
        MenuKuliner(nama: 'Cumi Bakar Sambal Matah', harga: 60000),
      ],
    ),
    Kuliner(
      id: 7,
      wisataId: 5,
      nama: 'Arsik Ikan Mas Parapat',
      foto: '$_foto/kuliner_arsik.jpg',
      lokasi: 'Parapat, Simalungun',
      jarakKm: 2.0,
      deskripsi: 'Ikan mas bumbu kuning andaliman khas Batak.',
      hargaMin: 40000,
      hargaMaks: 90000,
      jamBuka: '08.00 - 21.00 WIB',
      rating: 4.7,
      jumlahUlasan: 380,
      label: ['Khas Batak'],
      menuRekomendasi: [
        MenuKuliner(nama: 'Arsik Ikan Mas', harga: 75000),
        MenuKuliner(nama: 'Kopi Sidikalang', harga: 12000),
      ],
    ),
  ];

  // TODO: ganti dengan API Laravel
  static final List<Ulasan> ulasan = [
    Ulasan(
      id: 1,
      wisataId: 1,
      userId: 2,
      namaPengguna: 'Rina Wulandari',
      rating: 5,
      komentar: 'Lautnya jernih sekali, snorkeling di sini tak terlupakan.',
      tanggal: DateTime(2025, 4, 12),
    ),
    Ulasan(
      id: 2,
      wisataId: 1,
      userId: 3,
      namaPengguna: 'Andi Pratama',
      rating: 5,
      komentar: 'Pemandangan dari puncak Wayag luar biasa. Bawa air minum.',
      tanggal: DateTime(2025, 3, 2),
    ),
    Ulasan(
      id: 3,
      wisataId: 2,
      userId: 4,
      namaPengguna: 'Dewi Lestari',
      rating: 5,
      komentar: 'Sunrise-nya magis. Jaket tebal wajib, suhu sangat dingin.',
      tanggal: DateTime(2025, 5, 20),
    ),
    Ulasan(
      id: 4,
      wisataId: 2,
      userId: 5,
      namaPengguna: 'Bagus Setiawan',
      rating: 4,
      komentar: 'Ramai saat akhir pekan, lebih nyaman datang di hari kerja.',
      tanggal: DateTime(2025, 4, 30),
    ),
    Ulasan(
      id: 5,
      wisataId: 3,
      userId: 6,
      namaPengguna: 'Maya Sari',
      rating: 5,
      komentar: 'Pemandunya menjelaskan relief dengan sangat menarik.',
      tanggal: DateTime(2025, 2, 14),
    ),
    Ulasan(
      id: 6,
      wisataId: 4,
      userId: 7,
      namaPengguna: 'Yoga Mahendra',
      rating: 5,
      komentar: 'Pulau Padar wajib didaki pagi hari sebelum terik.',
      tanggal: DateTime(2025, 6, 1),
    ),
    Ulasan(
      id: 7,
      wisataId: 5,
      userId: 8,
      namaPengguna: 'Lamtiur Siregar',
      rating: 5,
      komentar: 'Udara sejuk, danaunya luas, dan budaya Bataknya kental.',
      tanggal: DateTime(2025, 5, 8),
    ),
  ];

  // TODO: ganti dengan API Laravel (daftar metode dari payment gateway)
  static const List<MetodePembayaran> metodePembayaran = [
    MetodePembayaran(
      kode: 'qris',
      nama: 'QRIS',
      singkatan: 'QRIS',
      keterangan: 'Bayar dengan aplikasi bank atau e-wallet apa pun',
      kelompok: KelompokMetode.instan,
    ),
    MetodePembayaran(
      kode: 'bca_va',
      nama: 'BCA Virtual Account',
      singkatan: 'BCA',
      keterangan: 'm-BCA, KlikBCA & ATM BCA',
      kelompok: KelompokMetode.virtualAccount,
      prefiksVa: '8077',
    ),
    MetodePembayaran(
      kode: 'mandiri_va',
      nama: 'Mandiri Virtual Account',
      singkatan: 'MDR',
      keterangan: "Livin' by Mandiri & ATM Mandiri",
      kelompok: KelompokMetode.virtualAccount,
      prefiksVa: '8900',
    ),
    MetodePembayaran(
      kode: 'bri_va',
      nama: 'BRI Virtual Account',
      singkatan: 'BRI',
      keterangan: 'BRImo & ATM BRI',
      kelompok: KelompokMetode.virtualAccount,
      prefiksVa: '2626',
    ),
    MetodePembayaran(
      kode: 'bni_va',
      nama: 'BNI Virtual Account',
      singkatan: 'BNI',
      keterangan: 'BNI Mobile Banking & ATM BNI',
      kelompok: KelompokMetode.virtualAccount,
      prefiksVa: '9888',
    ),
    MetodePembayaran(
      kode: 'gopay',
      nama: 'GoPay',
      singkatan: 'GoPay',
      keterangan: 'Konfirmasi di aplikasi Gojek',
      kelompok: KelompokMetode.eWallet,
    ),
    MetodePembayaran(
      kode: 'ovo',
      nama: 'OVO',
      singkatan: 'OVO',
      keterangan: 'Konfirmasi di aplikasi OVO',
      kelompok: KelompokMetode.eWallet,
    ),
    MetodePembayaran(
      kode: 'dana',
      nama: 'DANA',
      singkatan: 'DANA',
      keterangan: 'Konfirmasi di aplikasi DANA',
      kelompok: KelompokMetode.eWallet,
    ),
    MetodePembayaran(
      kode: 'shopeepay',
      nama: 'ShopeePay',
      singkatan: 'SPay',
      keterangan: 'Konfirmasi di aplikasi Shopee',
      kelompok: KelompokMetode.eWallet,
    ),
    MetodePembayaran(
      kode: 'bayar_di_lokasi',
      nama: 'Bayar Langsung di Lokasi Wisata',
      singkatan: 'Loket',
      keterangan: 'Bayar tunai/non-tunai di loket saat berkunjung',
      kelompok: KelompokMetode.diLokasi,
    ),
  ];
}
