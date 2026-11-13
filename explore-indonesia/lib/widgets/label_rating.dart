import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../utils/format.dart';

/// Label rating "★ 4.9 (1,2rb)" yang menempel di atas foto wisata.
class LabelRating extends StatelessWidget {
  const LabelRating({super.key, required this.rating, this.jumlahUlasan});

  final double rating;
  final int? jumlahUlasan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.putih.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 15, color: AppColors.aksen),
          const SizedBox(width: 3),
          Text(
            rating.toStringAsFixed(1),
            style: AppTeks.jakarta(
              12,
              tebal: FontWeight.w700,
              warna: AppColors.navy,
            ),
          ),
          if (jumlahUlasan != null) ...[
            const SizedBox(width: 3),
            Text(
              '(${Format.angkaRingkas(jumlahUlasan!)})',
              style: AppTeks.inter(11, warna: AppColors.teks),
            ),
          ],
        ],
      ),
    );
  }
}
