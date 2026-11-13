import 'package:flutter/material.dart';

import '../../../models/filter_wisata.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/bahasa.dart';

/// Kisi 3 kolom berisi tombol kategori (Alam, Pantai, Gunung, Kuliner,
/// Budaya, Air Terjun). Menekan tombol membuka Jelajah dengan saringannya.
class KisiKategori extends StatelessWidget {
  const KisiKategori({super.key, required this.daftar, required this.onPilih});

  final List<PintasanKategori> daftar;
  final ValueChanged<PintasanKategori> onPilih;

  static IconData ikonUntuk(String kunci) => switch (kunci) {
    'alam' => Icons.forest_outlined,
    'pantai' => Icons.surfing_rounded,
    'gunung' => Icons.landscape_outlined,
    'kuliner' => Icons.restaurant_rounded,
    'budaya' => Icons.account_balance_outlined,
    'air_terjun' => Icons.water_drop_outlined,
    _ => Icons.category_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true, // ikut tinggi isinya (ada di dalam ListView Beranda)
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.05,
      children: [
        for (final k in daftar)
          Material(
            color: AppColors.putih,
            borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
              onTap: () => onPilih(k),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primerLembut,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      ikonUntuk(k.ikon),
                      color: AppColors.primer,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trNama(k.nama),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTeks.jakarta(
                      13,
                      tebal: FontWeight.w600,
                      warna: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
