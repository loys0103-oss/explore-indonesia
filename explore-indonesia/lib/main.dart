import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/penyimpanan_lokal.dart';
import 'data/status_koneksi.dart';
import 'rute.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'widgets/indikator_koneksi.dart';

/// Titik awal aplikasi. Saat aplikasi dijalankan, fungsi main() dipanggil pertama.
Future<void> main() async {
  // Wajib dipanggil sebelum memakai fitur Flutter di dalam main()
  // (misalnya membuka penyimpanan lokal).
  WidgetsFlutterBinding.ensureInitialized();

  // Siapkan nama hari & bulan bahasa Indonesia ("Sabtu", "Mei")
  // supaya tanggal bisa ditulis seperti "Sabtu, 17 Mei 2025".
  await initializeDateFormatting('id_ID');
  await initializeDateFormatting('en_US'); // untuk pilihan bahasa English

  // Buka "buku catatan" di browser (onboarding & sesi login).
  await PenyimpananLokal.siapkan();

  // Mode Perjalanan Offline: pantau jaringan, dan sinkronkan data offline
  // setiap kali internet kembali.
  await StatusKoneksi.instance.mulai();
  pasangSinkronSaatOnline();

  runApp(const ExploreIndonesiaApp());
}

class ExploreIndonesiaApp extends StatelessWidget {
  const ExploreIndonesiaApp({super.key});

  /// Lebar maksimum tampilan. Desain dibuat untuk HP selebar 390px.
  /// Di Chrome laptop yang lebar, aplikasi tetap tampil seukuran HP
  /// di tengah layar, supaya tidak melar dan mirip dengan desain.
  static const lebarMaksimum = 430.0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Explore Indonesia',
      debugShowCheckedModeBanner: false, // sembunyikan pita "DEBUG"
      theme: AppTheme.light,
      scrollBehavior: const _GeserJugaDenganMouse(),
      // Pemberitahuan "koneksi sudah tersedia" bisa muncul di halaman mana pun.
      scaffoldMessengerKey: kunciPesanGlobal,
      // builder membungkus SEMUA halaman dengan bingkai selebar HP.
      builder: (context, child) => ColoredBox(
        color: AppColors.garis,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: lebarMaksimum),
            // Pita "Anda Sedang Offline" hanya muncul saat tidak ada internet.
            child: BingkaiOffline(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
      // Semua alamat halaman ada di rute.dart. Aplikasi dimulai dari Splash.
      initialRoute: Rute.splash,
      routes: Rute.semua,
      onGenerateInitialRoutes: Rute.ruteAwal,
      onGenerateRoute: Rute.buatRute, // tautan undangan /gabung/KODE
    );
  }
}

/// Secara bawaan, Flutter di web hanya mengizinkan "geser" dengan jari
/// (layar sentuh). Di Chrome laptop kita memakai mouse, jadi foto onboarding
/// dan daftar kartu tidak bisa diseret. Pengaturan ini menambahkan mouse
/// ke daftar alat yang boleh dipakai untuk menggeser.
class _GeserJugaDenganMouse extends MaterialScrollBehavior {
  const _GeserJugaDenganMouse();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}
