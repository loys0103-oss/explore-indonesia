import 'package:flutter/material.dart';

import '../models/metode_pembayaran.dart';
import '../theme/app_colors.dart';
import '../theme/app_teks.dart';

/// Kotak "logo" metode pembayaran berisi singkatan, misal "BCA", "OVO".
///
/// Sengaja memakai teks, bukan logo resmi bank/e-wallet, karena logo
/// adalah merek dagang milik masing-masing perusahaan. Logo resmi dapat
/// dipasang nanti sesuai pedoman dari payment gateway.
class LogoMetode extends StatelessWidget {
  const LogoMetode({super.key, required this.metode, this.ukuran = 44});

  final MetodePembayaran metode;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final diLokasi = metode.diLokasi;
    return Container(
      width: ukuran * 1.3,
      height: ukuran,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: diLokasi ? AppColors.suksesMuda : AppColors.primerLembut,
        borderRadius: BorderRadius.circular(10),
      ),
      child: diLokasi
          ? const Icon(Icons.storefront_outlined, color: AppColors.sukses)
          : FittedBox(
              child: Text(
                metode.singkatan,
                style: AppTeks.jakarta(
                  14,
                  tebal: FontWeight.w800,
                  warna: AppColors.primer,
                ),
              ),
            ),
    );
  }
}
