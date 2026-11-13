import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';

/// Tombol pilihan berbentuk pil, misal "Semua Destinasi", "Alam", "Gunung".
/// Yang dipilih: biru penuh teks putih. Yang lain: putih bergaris.
/// (design/destinasi.png)
class ChipPilihan extends StatelessWidget {
  const ChipPilihan({
    super.key,
    required this.label,
    required this.dipilih,
    required this.onTap,
    this.ikon,
    this.kecil = false,
  });

  final String label;
  final bool dipilih;
  final VoidCallback onTap;
  final IconData? ikon;
  final bool kecil; // true = untuk subkategori (lebih pendek)

  @override
  Widget build(BuildContext context) {
    final warna = dipilih ? AppColors.putih : AppColors.navy;
    return Semantics(
      selected: dipilih,
      button: true,
      child: Material(
        color: dipilih ? AppColors.primer : AppColors.putih,
        shape: StadiumBorder(
          side: BorderSide(color: dipilih ? AppColors.primer : AppColors.garis),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: kecil ? 12 : 14,
              vertical: kecil ? 6 : 9,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ikon != null) ...[
                  Icon(ikon, size: kecil ? 15 : 18, color: warna),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: AppTeks.jakarta(
                    kecil ? 12.5 : 13,
                    tebal: FontWeight.w700,
                    warna: warna,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
