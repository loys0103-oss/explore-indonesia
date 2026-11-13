import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Logo kotak kaca bergambar matahari + ombak (dipakai di Splash Screen,
/// lihat design/Splash Screen.png). Cocok di atas foto/latar gelap.
class LogoKaca extends StatelessWidget {
  const LogoKaca({super.key, this.ukuran = 80});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        color: AppColors.putih.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(ukuran * 0.25),
        border: Border.all(color: AppColors.putih.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.wb_sunny_rounded,
            color: AppColors.aksen,
            size: ukuran * 0.34,
          ),
          Icon(
            Icons.waves_rounded,
            color: AppColors.putih,
            size: ukuran * 0.36,
          ),
        ],
      ),
    );
  }
}

/// Logo lingkaran bergambar penanda lokasi (dipakai di halaman Login,
/// lihat design/Login_Explore_Indonesia 1.png). Cocok di latar terang.
class LogoPin extends StatelessWidget {
  const LogoPin({super.key, this.ukuran = 88});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: const BoxDecoration(
        color: AppColors.primerLembut,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.location_on_rounded,
        color: AppColors.primer,
        size: ukuran * 0.66,
        semanticLabel: 'Logo Explore Indonesia',
      ),
    );
  }
}

/// Logo kecil kotak biru untuk header di setiap tab (design/home.png).
class LogoMini extends StatelessWidget {
  const LogoMini({super.key, this.ukuran = 36});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ukuran,
      height: ukuran,
      decoration: BoxDecoration(
        color: AppColors.primer,
        borderRadius: BorderRadius.circular(ukuran * 0.3),
      ),
      child: Icon(
        Icons.travel_explore_rounded,
        color: AppColors.putih,
        size: ukuran * 0.6,
        semanticLabel: 'Logo Explore Indonesia',
      ),
    );
  }
}
