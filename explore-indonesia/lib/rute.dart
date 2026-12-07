import 'package:flutter/material.dart';

import 'data/liburan_bersama_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/bantuan/pusat_bantuan_screen.dart';
import 'screens/notifikasi/notifikasi_screen.dart';
import 'screens/offline/e_tiket_offline_screen.dart';
import 'screens/offline/info_offline_screen.dart';
import 'screens/offline/mode_offline_screen.dart';
import 'screens/pengaturan/bahasa_mata_uang_screen.dart';
import 'screens/pesanan/detail_pesanan_screen.dart';
import 'screens/pesanan/detail_pesanan_server_screen.dart';
import 'screens/pesanan/pesanan_dibuat_screen.dart';
import 'screens/profil/edit_profil_screen.dart';
import 'screens/profil/pengaturan_akun_screen.dart';
import 'screens/rencana/daftar_rencana_screen.dart';
import 'screens/rencana/detail_rencana_screen.dart';
import 'screens/booking/booking_screen.dart';
import 'screens/booking/konfirmasi_screen.dart';
import 'screens/detail/detail_wisata_screen.dart';
import 'screens/etiket/e_tiket_screen.dart';
import 'screens/etiket/e_tiket_server_screen.dart';
import 'screens/pembayaran/metode_pembayaran_screen.dart';
import 'screens/pembayaran/status_pembayaran_screen.dart';
import 'screens/galeri_komponen_screen.dart';
import 'screens/legal/terms_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/liburan_bersama/biaya_rencana_screen.dart';
import 'screens/liburan_bersama/buat_rencana_screen.dart';
import 'screens/liburan_bersama/detail_rencana_screen.dart';
import 'screens/liburan_bersama/gabung_rencana_screen.dart';
import 'screens/liburan_bersama/rencana_saya_screen.dart';
import 'screens/liburan_bersama/usulan_rencana_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/tips/tips_screen.dart';
import 'screens/utama/utama_screen.dart';

/// Daftar "alamat" semua halaman aplikasi.
///
/// Perumpamaan: seperti daftar nomor ruangan di sebuah gedung.
/// Untuk pindah halaman cukup sebut alamatnya:
///   Navigator.pushNamed(context, Rute.login);
/// Kalau nama alamat salah ketik, Dart langsung memberi error saat analyze,
/// jadi lebih aman daripada menulis teks '/login' berulang-ulang.
class Rute {
  Rute._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const daftar = '/daftar';
  static const ketentuan = '/ketentuan';

  /// Halaman utama setelah login: Beranda + navigasi bawah 5 menu.
  static const beranda = '/beranda';

  /// Halaman DOKUMENTASI komponen Tahap 1 (dibuka dari menu Profil).
  /// Bukan halaman utama aplikasi.
  static const galeri = '/galeri';

  /// Detail wisata. Wajib mengirim id: pushNamed(detail, arguments: id).
  static const detail = '/detail';

  /// Tips wisata ramah lingkungan.
  static const tips = '/tips';

  // ---- Alur pemesanan (argumen ditulis di setiap baris) ----
  /// arguments: DetailWisata
  static const booking = '/booking';

  /// arguments: DrafPemesanan
  static const konfirmasi = '/booking/konfirmasi';

  /// arguments: id pemesanan (int)
  static const metodeBayar = '/pembayaran/metode';

  /// arguments: id pemesanan (int)
  static const statusBayar = '/pembayaran/status';

  /// arguments: id pemesanan (int)
  static const eTiket = '/e-tiket';

  // ---- Pesanan, profil & halaman pendukung (Tahap 5) ----
  /// arguments: id pemesanan (int)
  static const detailPesanan = '/pesanan/detail';

  /// Pesanan baru dari server (Langkah 7). arguments: PesananServer
  static const pesananDibuat = '/pesanan/dibuat';

  /// Detail pesanan dari server (Langkah 7B). arguments: PesananServer
  static const detailPesananServer = '/pesanan/server';

  /// E-tiket dari server (Langkah 7C). arguments: PesananServer
  static const eTiketServer = '/e-tiket/server';
  static const editProfil = '/profil/edit';
  static const pengaturanAkun = '/profil/akun';
  static const notifikasi = '/notifikasi';
  static const bahasa = '/pengaturan/bahasa';
  static const bantuan = '/bantuan';

  // ---- Rencana Perjalanan & Anggaran ----
  /// Daftar semua rencana perjalanan.
  static const rencana = '/rencana';

  /// arguments: id rencana (int)
  static const detailRencana = '/rencana/detail';

  // ---- Mode Perjalanan Offline ----
  static const modeOffline = '/offline';

  /// Info destinasi yang sudah diunduh. arguments: id destinasi (int)
  static const infoOffline = '/offline/info';

  /// Salinan e-tiket di perangkat. arguments: id pesanan (int)
  static const eTiketOffline = '/offline/e-tiket';

  // ---- Rencana Liburan Bersama (grup, voting, biaya bersama) ----
  // Alamatnya memakai awalan /liburan-bersama supaya tidak bertabrakan
  // dengan fitur Rencana Perjalanan (/rencana).

  /// Daftar rencana liburan bersama yang saya ikuti (dari menu Profil).
  static const liburanBersama = '/liburan-bersama';

  static const buatLiburanBersama = '/liburan-bersama/buat';

  /// arguments: id rencana (int)
  static const detailLiburanBersama = '/liburan-bersama/detail';

  /// arguments: kode undangan (String), boleh kosong.
  /// Tautan undangan memakai alamat '/gabung/KODE' (lihat [buatRute]).
  static const gabungLiburanBersama = '/liburan-bersama/gabung';

  /// Usulan destinasi & voting. arguments: Rencana
  static const usulanLiburanBersama = '/liburan-bersama/usulan';

  /// Biaya bersama & pembagian biaya. arguments: Rencana (beserta anggota)
  static const biayaLiburanBersama = '/liburan-bersama/biaya';

  static Map<String, WidgetBuilder> get semua => {
    liburanBersama: (_) => const RencanaSayaScreen(),
    buatLiburanBersama: (_) => const BuatRencanaScreen(),
    detailLiburanBersama: (_) => const DetailLiburanBersamaScreen(),
    gabungLiburanBersama: (_) => const GabungRencanaScreen(),
    usulanLiburanBersama: (_) => const UsulanRencanaScreen(),
    biayaLiburanBersama: (_) => const BiayaRencanaScreen(),
    detail: (_) => const DetailWisataScreen(),
    tips: (_) => const TipsScreen(),
    booking: (_) => const BookingScreen(),
    konfirmasi: (_) => const KonfirmasiScreen(),
    metodeBayar: (_) => const MetodePembayaranScreen(),
    statusBayar: (_) => const StatusPembayaranScreen(),
    eTiket: (_) => const ETiketScreen(),
    detailPesanan: (_) => const DetailPesananScreen(),
    pesananDibuat: (_) => const PesananDibuatScreen(),
    detailPesananServer: (_) => const DetailPesananServerScreen(),
    eTiketServer: (_) => const ETiketServerScreen(),
    editProfil: (_) => const EditProfilScreen(),
    pengaturanAkun: (_) => const PengaturanAkunScreen(),
    notifikasi: (_) => const NotifikasiScreen(),
    bahasa: (_) => const BahasaMataUangScreen(),
    bantuan: (_) => const PusatBantuanScreen(),
    rencana: (_) => const DaftarRencanaScreen(),
    detailRencana: (_) => const DetailRencanaScreen(),
    modeOffline: (_) => const ModeOfflineScreen(),
    infoOffline: (_) => const InfoOfflineScreen(),
    eTiketOffline: (_) => const ETiketOfflineScreen(),
    splash: (_) => const SplashScreen(),
    onboarding: (_) => const OnboardingScreen(),
    login: (_) => const LoginScreen(),
    daftar: (_) => const RegisterScreen(),
    ketentuan: (_) => const TermsScreen(),
    beranda: (_) => const UtamaScreen(),
    galeri: (_) => const GaleriKomponenScreen(),
  };

  /// Halaman pertama saat aplikasi dibuka, di-refresh, atau di-hot restart.
  ///
  /// SELALU Splash Screen, apa pun alamat yang tersimpan di browser.
  /// Splash lalu memutuskan tujuan: Beranda (sudah login + "Ingat saya"),
  /// Login (onboarding sudah pernah dilihat), atau Onboarding.
  ///
  /// Kenapa? Sebelumnya aplikasi mengikuti alamat browser. Setelah membuka
  /// Galeri Komponen (alamat /#/galeri), setiap refresh/hot restart langsung
  /// membuka Galeri, bukan Splash.
  ///
  /// Pengecualian kecil: TAUTAN UNDANGAN (/#/gabung/KODE). Aplikasi tetap
  /// mulai dari Splash, tetapi kodenya disimpan dulu, lalu halaman Gabung
  /// dibuka otomatis setelah pengguna sampai di Beranda (lihat UtamaScreen).
  static List<Route<dynamic>> ruteAwal(String alamat) {
    final kode = LiburanBersamaRepository.kodeDariAlamat(alamat);
    if (kode != null) LiburanBersamaRepository.undanganTertunda = kode;
    return [
      MaterialPageRoute(
        builder: semua[splash]!,
        settings: const RouteSettings(name: splash),
      ),
    ];
  }

  /// Alamat yang tidak ada di [semua]. Dipakai saat tautan undangan
  /// (/#/gabung/KODE) ditempel di Chrome ketika aplikasi SUDAH terbuka.
  /// Alamat lain yang tidak dikenal -> null (Flutter menampilkan error).
  static Route<dynamic>? buatRute(RouteSettings settings) {
    final kode = LiburanBersamaRepository.kodeDariAlamat(settings.name);
    if (kode == null) return null;
    return MaterialPageRoute(
      builder: (_) => GabungRencanaScreen(kode: kode),
      settings: settings,
    );
  }
}
