import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/penyimpanan_lokal.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/logo_aplikasi.dart';
import '../../widgets/tombol_utama.dart';
import '../../utils/bahasa.dart';

/// Halaman pembuka (design/Splash Screen.png).
///
/// Alur:
/// 1. Tampilkan foto + logo dengan animasi muncul perlahan.
/// 2. Setelah ±3 detik (atau saat tombol "Mulai Berpetualang" ditekan),
///    pindah ke halaman berikutnya:
///    - sudah login & "Ingat saya"   -> Beranda
///    - pernah melihat onboarding    -> Login
///    - pertama kali membuka aplikasi -> Onboarding
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // AnimationController = "pengatur waktu" animasi, berjalan dari 0 ke 1.
  late final AnimationController _animasi = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  Timer? _timer;
  bool _sudahPindah = false; // penjaga supaya tidak pindah halaman 2 kali

  static const _lamaTampil = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    _timer = Timer(_lamaTampil, _lanjut);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animasi.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (_sudahPindah || !mounted) return;
    _sudahPindah = true;
    _timer?.cancel();

    final String tujuan;
    if (AuthRepository.instance.pulihkanSesi() != null) {
      tujuan = Rute.beranda;
    } else if (PenyimpananLokal.onboardingSelesai) {
      tujuan = Rute.login;
    } else {
      tujuan = Rute.onboarding;
    }
    // pushReplacementNamed = ganti halaman ini, jadi tombol "kembali"
    // tidak akan membawa pengguna ke Splash lagi.
    Navigator.pushReplacementNamed(context, tujuan);
  }

  /// Animasi muncul (memudar + naik sedikit) yang dimulai bergantian.
  Widget _muncul({required double mulai, required Widget child}) {
    final kurva = CurvedAnimation(
      parent: _animasi,
      curve: Interval(mulai, (mulai + 0.5).clamp(0, 1), curve: Curves.easeOut),
    );
    return FadeTransition(
      opacity: kurva,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(kurva),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ---- Foto latar (memakai widget GambarWisata dari Tahap 1) ----
          const GambarWisata(url: 'assets/images/ui/splash.jpg'),
          // ---- Lapisan gelap agar tulisan putih terbaca ----
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.navy.withValues(alpha: 0.55),
                  AppColors.navy.withValues(alpha: 0.15),
                  AppColors.navy.withValues(alpha: 0.35),
                  AppColors.navy.withValues(alpha: 0.9),
                ],
                stops: const [0, 0.3, 0.6, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  _muncul(mulai: 0, child: const _PilKaca()),
                  const Spacer(flex: 3),
                  _muncul(
                    mulai: 0.1,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.8, end: 1.0).animate(
                        CurvedAnimation(
                          parent: _animasi,
                          curve: Curves.easeOutBack,
                        ),
                      ),
                      child: const LogoKaca(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _muncul(
                    mulai: 0.2,
                    child: Text(
                      'Explore Indonesia',
                      textAlign: TextAlign.center,
                      style: AppTeks.jakarta(
                        32,
                        tebal: FontWeight.w800,
                        warna: AppColors.putih,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _muncul(
                    mulai: 0.3,
                    child: Text(
                      tr(
                        'Jelajahi Keindahan Nusantara',
                        'Discover the Beauty of the Archipelago',
                      ),
                      textAlign: TextAlign.center,
                      style: AppTeks.jakarta(
                        16,
                        tebal: FontWeight.w500,
                        warna: AppColors.putih.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _muncul(mulai: 0.4, child: const _PilPulau()),
                  const Spacer(flex: 4),
                  _muncul(
                    mulai: 0.5,
                    child: Row(
                      children: [
                        Expanded(
                          child: _KotakKategori(
                            Icons.forest_outlined,
                            tr('Alam', 'Nature'),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _KotakKategori(
                            Icons.beach_access_outlined,
                            tr('Pantai', 'Beach'),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: _KotakKategori(
                            Icons.restaurant_outlined,
                            tr('Kuliner', 'Culinary'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _muncul(
                    mulai: 0.5,
                    child: SizedBox(
                      height: 58,
                      child: TombolUtama(
                        label: tr('Mulai Berpetualang', 'Start Exploring'),
                        ikon: Icons.arrow_forward,
                        ikonDiKanan: true,
                        onPressed: _lanjut,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tr('Versi 1.0.0', 'Version 1.0.0'),
                    style: AppTeks.inter(
                      12,
                      warna: AppColors.putih.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pil kaca di bagian atas: "JELAJAHI NUSANTARA".
class _PilKaca extends StatelessWidget {
  const _PilKaca();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.putih.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.putih.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.explore_outlined, size: 15, color: AppColors.aksen),
          const SizedBox(width: 8),
          Text(
            tr('JELAJAHI NUSANTARA', 'EXPLORE THE ARCHIPELAGO'),
            style: AppTeks.jakarta(
              11,
              tebal: FontWeight.w700,
              warna: AppColors.putih,
            ).copyWith(letterSpacing: 1.2),
          ),
        ],
      ),
    );
  }
}

/// Pil gelap: "• 17.000+ Pulau • Keindahan Tak Terbatas".
class _PilPulau extends StatelessWidget {
  const _PilPulau();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.navy.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.putih.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.aksen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              tr(
                '17.000+ Pulau • Keindahan Tak Terbatas',
                '17,000+ Islands • Endless Beauty',
              ),
              style: AppTeks.jakarta(13, warna: AppColors.putih),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak kaca kecil berisi ikon + nama kategori (hanya informasi).
class _KotakKategori extends StatelessWidget {
  const _KotakKategori(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.putih.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.putih.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          Icon(ikon, color: AppColors.putih, size: 20),
          const SizedBox(height: 4),
          Text(
            teks,
            style: AppTeks.jakarta(
              12.5,
              tebal: FontWeight.w600,
              warna: AppColors.putih,
            ),
          ),
        ],
      ),
    );
  }
}
