import 'package:flutter/material.dart';

import '../utils/bahasa.dart';

/// Isi 3 slide onboarding (design/Onboarding.png).
///
/// Ini teks tetap milik aplikasi (seperti tulisan di brosur), bukan data
/// dari database, jadi tidak perlu diganti dengan API Laravel.
/// Dipisah dari halaman supaya teksnya mudah diubah tanpa menyentuh tampilan.
class SlideOnboarding {
  const SlideOnboarding({
    required this.foto,
    required this.rating,
    required this.namaTempat,
    required this.lokasi,
    required this.labelSudut,
    required this.ikonTempat,
    required this.judul,
    required this.deskripsi,
    this.fitur = const [],
    this.metodeBayar = const [],
  });

  final String foto;
  final String rating; // pil di kiri atas foto, misal "4.9/5"
  final String namaTempat; // kartu putih di bawah foto
  final String lokasi;
  final String labelSudut; // pil kecil di kanan kartu, misal "Tren #1"
  final IconData ikonTempat;
  final String judul;
  final String deskripsi;
  final List<FiturSlide> fitur; // chip kecil di bawah deskripsi
  final List<FiturSlide> metodeBayar; // kotak metode bayar (slide 3)
}

class FiturSlide {
  const FiturSlide(this.ikon, this.teks, [this.keterangan = '']);
  final IconData ikon;
  final String teks;
  final String keterangan;
}

/// Label merek di kiri atas onboarding, sesuai desain Figma.
const labelMerekOnboarding = 'NUSANTARA GO';

/// Getter (bukan const) supaya isinya ikut bahasa yang dipilih.
List<SlideOnboarding> get kontenOnboarding => [
  // ---- Slide 1: Temukan Destinasi Impianmu ----
  SlideOnboarding(
    foto: 'assets/images/contoh/bromo.jpg',
    rating: '4.9/5', // sama dengan rating Bromo di data contoh
    namaTempat: 'Gunung Bromo',
    lokasi: 'Jawa Timur, ID',
    labelSudut: tr('Tren #1', 'Trending #1'),
    ikonTempat: Icons.landscape_outlined,
    judul: tr('Temukan Destinasi Impianmu', 'Find Your Dream Destination'),
    deskripsi: tr(
      'Dapatkan rekomendasi wisata terbaik di seluruh Indonesia, dari pegunungan, pantai, hingga kuliner khas daerah.',
      'Get the best travel recommendations across Indonesia, from mountains and beaches to regional food.',
    ),
    fitur: [
      FiturSlide(
        Icons.recommend_outlined,
        tr('Rekomendasi Wisata', 'Recommendations'),
      ),
      FiturSlide(Icons.forest_outlined, tr('Alam & Pantai', 'Nature & Beach')),
      FiturSlide(Icons.restaurant_outlined, tr('Kuliner Lokal', 'Local Food')),
    ],
  ),

  // ---- Slide 2: Jelajahi Keindahan Indonesia ----
  SlideOnboarding(
    foto: 'assets/images/contoh/danau_toba.jpg',
    rating: '4.8/5', // sama dengan rating Danau Toba di data contoh
    namaTempat: 'Danau Toba & Samosir',
    lokasi: 'Sumatera Utara, ID',
    labelSudut: tr('Alam', 'Nature'),
    ikonTempat: Icons.water_outlined,
    judul: tr(
      'Jelajahi Keindahan Indonesia',
      'Explore the Beauty of Indonesia',
    ),
    deskripsi: tr(
      'Ribuan destinasi dari Sabang sampai Merauke lengkap dengan lokasi, galeri foto, dan detail wisata sebelum kamu berangkat.',
      'Thousands of destinations from Sabang to Merauke with locations, photo galleries, and details before you go.',
    ),
    fitur: [
      FiturSlide(
        Icons.location_on_outlined,
        tr('Info Lokasi', 'Location Info'),
      ),
      FiturSlide(
        Icons.photo_library_outlined,
        tr('Galeri Foto', 'Photo Gallery'),
      ),
      FiturSlide(Icons.info_outline, tr('Detail Wisata', 'Attraction Details')),
    ],
  ),

  // ---- Slide 3: Pesan Tiket dengan Mudah ----
  SlideOnboarding(
    foto: 'assets/images/contoh/labuan_bajo.jpg',
    rating: '5.0/5', // sama dengan rating Labuan Bajo di data contoh
    namaTempat: 'Labuan Bajo',
    lokasi: 'Nusa Tenggara Timur, ID',
    labelSudut: tr('E-Tiket', 'E-Ticket'),
    ikonTempat: Icons.confirmation_number_outlined,
    judul: tr('Pesan Tiket dengan Mudah', 'Book Tickets Easily'),
    deskripsi: tr(
      'Pilih tanggal kunjungan dan jumlah tiket, lalu pilih cara bayar yang paling nyaman untukmu.',
      'Choose your visit date and number of tickets, then pick the payment method that suits you best.',
    ),
    metodeBayar: [
      FiturSlide(
        Icons.account_balance_wallet_outlined,
        tr('Bayar Online', 'Pay Online'),
        tr('QRIS, Transfer Bank, E-Wallet', 'QRIS, Bank Transfer, E-Wallet'),
      ),
      FiturSlide(
        Icons.storefront_outlined,
        tr('Bayar di Lokasi', 'Pay at Location'),
        tr(
          'Bayar langsung di loket wisata',
          'Pay directly at the ticket counter',
        ),
      ),
    ],
  ),
];
