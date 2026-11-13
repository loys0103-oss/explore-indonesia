import 'package:flutter/material.dart';

/// Semua warna aplikasi, diambil dari desain Figma Explore Indonesia.
///
/// Perumpamaan: ini seperti "kotak cat" milik aplikasi. Halaman tidak boleh
/// mencampur warna sendiri, cukup ambil dari kotak ini, misalnya
/// `AppColors.primer`. Kalau suatu hari warnanya mau diganti, cukup ubah di sini.
class AppColors {
  // ---- Warna utama (dari instruksi desain) ----

  /// Biru utama: tombol, link, menu aktif.
  static const primer = Color(0xFF004AC6);

  /// Biru gelap: tombol saat ditekan.
  static const primerTua = Color(0xFF003A9E);

  /// Biru sangat muda: latar chip, kotak info.
  static const primerMuda = Color(0xFFEFF4FF);

  /// Warna judul.
  static const navy = Color(0xFF0B1C30);

  /// Teks biasa.
  static const teks = Color(0xFF434655);

  /// Teks keterangan (lebih pudar).
  static const pudar = Color(0xFF737686);

  /// Latar halaman.
  static const latar = Color(0xFFF8F9FF);

  /// Oranye: bintang rating, label promo.
  static const aksen = Color(0xFFF2994A);

  /// Hijau: berhasil, data valid.
  static const sukses = Color(0xFF006242);

  /// Merah: gagal, error, keluar akun.
  static const bahaya = Color(0xFFBA1A1A);

  // ---- Warna pendukung ----
  // Warna di bawah ini tidak disebut di instruksi, tetapi terlihat di gambar
  // desain (misalnya garis kotak isian, latar label hijau/merah muda).

  static const putih = Colors.white;

  /// Garis tepi kotak isian & garis pemisah.
  static const garis = Color(0xFFDDE1EA);

  /// Latar label hijau, misal "Siap Digunakan".
  static const suksesMuda = Color(0xFFDDF5E9);

  /// Latar label merah, misal "Gagal".
  static const bahayaMuda = Color(0xFFFFDAD6);

  /// Latar label oranye, misal "Menunggu Pembayaran".
  static const aksenMuda = Color(0xFFFFE9D2);

  /// Merah hati pada tombol favorit.
  static const favorit = Color(0xFFD32F2F);

  /// Teks oranye tua di atas latar aksenMuda (agar mudah dibaca).
  static const aksenTua = Color(0xFF9A4F00);

  /// Bintang rating di atas latar putih (emas tua).
  static const bintang = Color(0xFF9A6B00);

  // ---- Warna latar lembut (dari gambar desain Tahap 2) ----

  /// Biru muda sedikit lebih tua dari primerMuda: kotak ikon, logo Login,
  /// tombol kembali persegi, kotak info.
  static const primerLembut = Color(0xFFE3ECFD);

  /// Abu kebiruan: pil label ("Populer", "Draf v1.0"), latar pilihan tab.
  static const abuBiru = Color(0xFFE2E8F2);

  /// Latar kartu/chip yang sangat lembut (abu-ungu muda).
  static const latarLembut = Color(0xFFF0F2FB);

  // ---- Biru laut (diambil dari piksel design/Onboarding.png) ----
  // BUKAN pengganti warna primer. Hanya untuk tampilan yang di desainnya
  // memang memakai biru yang lebih terang ini (tombol & indikator Onboarding).

  /// Biru laut terang: tombol "Lanjut", indikator halaman aktif.
  static const biruLaut = Color(0xFF0979D1);

  /// Biru laut tua: ikon hati, ikon di label "NUSANTARA GO".
  static const biruLautTua = Color(0xFF005FA8);

  /// Latar label "NUSANTARA GO".
  static const biruLautMuda = Color(0xFFDCE9FF);
}
