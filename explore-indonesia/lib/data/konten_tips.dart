import 'package:flutter/material.dart';

import '../utils/bahasa.dart';

/// Isi halaman Tips Wisata Ramah Lingkungan
/// (design/Wisata Ramah Lingkungan - Eksplore Indonesia.png).
///
/// Ini teks panduan tetap milik aplikasi (seperti brosur), bukan data
/// dari database, jadi tidak perlu diganti dengan API Laravel.
class TipsWisata {
  const TipsWisata({
    required this.ikon,
    required this.label,
    required this.judul,
    required this.isi,
  });

  final IconData ikon;
  final String label;
  final String judul;
  final String isi;
}

/// Getter (bukan const) supaya isinya ikut bahasa yang dipilih.
List<TipsWisata> get tipsRamahLingkungan => [
  TipsWisata(
    ikon: Icons.local_drink_outlined,
    label: tr('Bebas Sampah Plastik', 'Plastic-Free'),
    judul: tr('Bawa botol minum sendiri', 'Bring your own water bottle'),
    isi: tr(
      'Gunakan tumbler isi ulang untuk mengurangi sampah plastik sekali pakai di kawasan wisata alam dan pantai.',
      'Use a refillable tumbler to reduce single-use plastic waste at nature and beach attractions.',
    ),
  ),
  TipsWisata(
    ikon: Icons.scuba_diving_outlined,
    label: tr('Konservasi Laut', 'Marine Conservation'),
    judul: tr('Jangan sentuh terumbu karang', 'Do not touch the coral reefs'),
    isi: tr(
      'Jaga jarak saat snorkeling atau diving. Sentuhan fisik dan pijakan kaki dapat merusak karang yang tumbuh selama ratusan tahun.',
      'Keep your distance when snorkeling or diving. Touching or stepping on coral can destroy reefs that took hundreds of years to grow.',
    ),
  ),
  TipsWisata(
    ikon: Icons.delete_outline_rounded,
    label: 'Zero Waste',
    judul: tr('Bawa pulang sampahmu', 'Take your trash home'),
    isi: tr(
      'Siapkan kantong sampah sendiri saat mendaki gunung atau menjelajah pulau, lalu buang di tempat pembuangan resmi.',
      'Bring your own trash bag when hiking or island hopping, then dispose of it at an official site.',
    ),
  ),
  TipsWisata(
    ikon: Icons.forest_outlined,
    label: tr('Lindungi Alam', 'Protect Nature'),
    judul: tr('Tetap di jalur resmi', 'Stay on official trails'),
    isi: tr(
      'Jangan memetik tanaman, memberi makan, atau mengganggu satwa liar. Berjalan di jalur yang disediakan membantu menjaga habitat alami.',
      'Do not pick plants, feed, or disturb wildlife. Walking on marked trails helps protect natural habitats.',
    ),
  ),
  TipsWisata(
    ikon: Icons.wb_sunny_outlined,
    label: tr('Ramah Karang', 'Reef-Friendly'),
    judul: tr('Pakai tabir surya ramah karang', 'Use reef-safe sunscreen'),
    isi: tr(
      'Pilih tabir surya berlabel reef-safe agar bahan kimianya tidak merusak biota laut saat kamu berenang.',
      'Choose reef-safe sunscreen so its chemicals do not harm marine life while you swim.',
    ),
  ),
  TipsWisata(
    ikon: Icons.volunteer_activism_outlined,
    label: tr('Etika Wisata', 'Travel Etiquette'),
    judul: tr('Berpakaian & bersikap sopan', 'Dress & behave respectfully'),
    isi: tr(
      'Ikuti aturan di tempat ibadah dan situs budaya, minta izin sebelum memotret warga, dan jangan mencoret atau memanjat bangunan bersejarah.',
      'Follow the rules at places of worship and cultural sites, ask before photographing locals, and never scratch or climb historic buildings.',
    ),
  ),
  TipsWisata(
    ikon: Icons.storefront_outlined,
    label: tr('Pemberdayaan Lokal', 'Local Empowerment'),
    judul: tr(
      'Dukung UMKM & hormati adat',
      'Support local businesses & respect customs',
    ),
    isi: tr(
      'Beli cendera mata dari perajin lokal, nikmati kuliner setempat, dan patuhi aturan adat yang berlaku di desa wisata.',
      'Buy souvenirs from local artisans, enjoy local food, and follow the customs of tourism villages.',
    ),
  ),
];
