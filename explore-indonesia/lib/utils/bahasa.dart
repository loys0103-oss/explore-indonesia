import '../data/preferensi_repository.dart';
import '../models/filter_wisata.dart';
import '../models/metode_pembayaran.dart';
import '../models/pemesanan.dart';
import '../models/pengajuan_refund.dart';
import '../models/preferensi.dart';
import '../models/status.dart';

/// Pilih teks sesuai bahasa yang dipilih pengguna.
///
/// Contoh: `tr('Beranda', 'Home')` -> "Beranda" (Indonesia, bawaan)
/// atau "Home" (English).
///
/// Yang diterjemahkan: semua teks tampilan aplikasi (judul, tombol, label,
/// status, pesan) dan konten statis milik aplikasi.
/// Yang TIDAK diterjemahkan di aplikasi: isi data dari server (deskripsi
/// wisata, ulasan, kuliner, fasilitas). Nanti API Laravel yang mengirim
/// versi bahasanya.
String tr(String indonesia, String inggris) =>
    PreferensiRepository.instance.inggris ? inggris : indonesia;

/// true kalau bahasa tampilan = English.
bool get bahasaInggris => PreferensiRepository.instance.inggris;

/// Kode locale untuk format tanggal ("id_ID" atau "en_US").
String get localeTanggal => bahasaInggris ? 'en_US' : 'id_ID';

// ---------------------------------------------------------------- kamus
// Nama tetap (kategori & jenis tiket) yang dipakai di banyak halaman.
const _kamus = {
  // kategori & subkategori
  'Alam': 'Nature',
  'Pantai': 'Beach',
  'Kuliner': 'Culinary',
  'Budaya': 'Culture',
  'Gunung': 'Mountain',
  'Air Terjun': 'Waterfall',
  'Danau': 'Lake',
  'Hutan': 'Forest',
  'Bukit': 'Hill',
  'Wisata': 'Attraction',
  'Lainnya': 'Other',
  // jenis tiket
  'Dewasa': 'Adult',
  'Anak-anak': 'Child',
  'Wisatawan Mancanegara': 'Foreign Tourist',
  // kelompok notifikasi
  'Pesanan': 'Bookings',
  'Pembayaran': 'Payments',
  'Pengingat': 'Reminders',
  'Info': 'Info',
  // topik Pusat Bantuan
  'Pemesanan': 'Booking',
  'Pembatalan': 'Cancellation',
  'Akun': 'Account',
  'E-Tiket': 'E-Ticket',
  // label tema wisata
  'Petualangan': 'Adventure',
  'Bahari': 'Marine',
  'Cagar Budaya': 'Heritage Site',
  'Keluarga': 'Family',
  'Taman Nasional': 'National Park',
  // alasan pembatalan (AturanPembatalan.pilihanAlasan)
  'Rencana perjalanan berubah': 'Travel plans changed',
  'Salah memilih tanggal atau jumlah tiket': 'Wrong date or ticket quantity',
  'Ingin mengganti metode pembayaran': 'Want to change payment method',
  'Menemukan harga atau destinasi lain': 'Found another price or destination',
  'Alasan lainnya': 'Other reason',
};

/// Terjemahkan nama tetap (kategori/jenis tiket). Nama yang tidak ada di
/// kamus dikembalikan apa adanya.
String trNama(String nama) => bahasaInggris ? (_kamus[nama] ?? nama) : nama;

/// Ringkasan tiket "2 Dewasa, 1 Anak-anak" dalam bahasa terpilih.
String trRingkasanTiket(Iterable<(String, int)> tiket) => tiket
    .where((t) => t.$2 > 0)
    .map((t) => '${t.$2} ${trNama(t.$1)}')
    .join(', ');

/// Ringkasan tiket sebuah pesanan dalam bahasa terpilih.
extension RingkasanTampil on Pemesanan {
  String get ringkasanTampil =>
      trRingkasanTiket(detail.map((d) => (d.jenisTiket, d.jumlah)));
}

// ---------------------------------------------------------------- preferensi
extension NamaTampilMataUang on MataUang {
  String get namaTampil => switch (this) {
    MataUang.idr => tr('IDR — Rupiah Indonesia', 'IDR — Indonesian Rupiah'),
    MataUang.usd => tr('USD — Dolar Amerika Serikat', 'USD — US Dollar'),
  };
}

extension KeteranganTampilBahasa on Bahasa {
  String get keteranganTampil => switch (this) {
    Bahasa.indonesia => tr('Bawaan (Default)', 'Default'),
    Bahasa.inggris => 'English (US)',
  };
}

// ---------------------------------------------------------------- urutan
extension LabelUrutan on UrutanWisata {
  String get labelTampil => switch (this) {
    UrutanWisata.populer => tr('Paling Populer', 'Most Popular'),
    UrutanWisata.ratingTertinggi => tr('Rating Tertinggi', 'Highest Rated'),
    UrutanWisata.hargaTerendah => tr('Harga Terendah', 'Lowest Price'),
    UrutanWisata.hargaTertinggi => tr('Harga Tertinggi', 'Highest Price'),
  };
}

// ---------------------------------------------------------------- status
extension LabelStatusPemesanan on StatusPemesanan {
  String get labelTampil => switch (this) {
    StatusPemesanan.menungguPembayaran => tr(
      'Menunggu Pembayaran',
      'Awaiting Payment',
    ),
    StatusPemesanan.aktif => tr('Siap Digunakan', 'Ready to Use'),
    StatusPemesanan.selesai => tr('Selesai', 'Completed'),
    StatusPemesanan.dibatalkan => tr('Dibatalkan', 'Cancelled'),
    StatusPemesanan.gagal => tr('Gagal', 'Failed'),
  };
}

extension LabelStatusPembayaran on StatusPembayaran {
  String get labelTampil => switch (this) {
    StatusPembayaran.menunggu => tr('Menunggu Pembayaran', 'Awaiting Payment'),
    StatusPembayaran.berhasil => tr('Lunas', 'Paid'),
    StatusPembayaran.gagal => tr('Gagal', 'Failed'),
    StatusPembayaran.kedaluwarsa => tr('Kedaluwarsa', 'Expired'),
  };
}

extension LabelStatusTiket on StatusTiket {
  String get labelTampil => switch (this) {
    StatusTiket.belumDigunakan => tr('Belum Digunakan', 'Not Used Yet'),
    StatusTiket.sudahDigunakan => tr('Sudah Digunakan', 'Used'),
    StatusTiket.hangus => tr('Hangus', 'Void'),
  };
}

extension LabelKelompokMetode on KelompokMetode {
  String get labelTampil => switch (this) {
    KelompokMetode.virtualAccount => 'Virtual Account',
    KelompokMetode.instan => 'QRIS',
    KelompokMetode.eWallet => tr('Dompet Digital', 'E-Wallet'),
    KelompokMetode.diLokasi => tr('Bayar di Lokasi', 'Pay at Location'),
  };
}

// ---------------------------------------------------------------- data server
/// Teks DATA dari server (deskripsi, fasilitas, aktivitas, dll.).
/// English dipakai HANYA kalau server menyediakan terjemahannya; kalau
/// belum ada, tampilkan teks asli Bahasa Indonesia (tidak dikarang).
String teksData(String asli, String? inggris) =>
    bahasaInggris && inggris != null && inggris.trim().isNotEmpty
    ? inggris
    : asli;

/// true = sedang English, tetapi ada data yang belum punya terjemahan
/// dari server (tampilkan catatan fallback).
bool tanpaTerjemahan(Iterable<String?> daftarInggris) =>
    bahasaInggris && daftarInggris.any((e) => e == null || e.trim().isEmpty);

// ---------------------------------------------------------------- refund
extension LabelStatusRefund on StatusRefund {
  String get labelTampil => switch (this) {
    StatusRefund.diajukan => tr(
      'Diajukan • menunggu proses manual',
      'Requested • awaiting manual processing',
    ),
    StatusRefund.diproses => tr('Sedang diproses', 'Processing'),
    StatusRefund.selesai => tr('Dana sudah dikembalikan', 'Refunded'),
    StatusRefund.ditolak => tr('Ditolak', 'Rejected'),
  };
}
