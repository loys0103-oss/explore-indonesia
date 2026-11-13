import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';

/// Label kecil berbentuk pil, misal "Bahari", "UNESCO", "Siap Digunakan".
///
/// Warna bawaan: latar biru muda + teks biru. Bisa diganti, misalnya
/// latar hijau muda + teks hijau untuk status sukses.
class Lencana extends StatelessWidget {
  const Lencana({
    super.key,
    required this.teks,
    this.warnaLatar = AppColors.primerMuda,
    this.warnaTeks = AppColors.primer,
    this.ikon,
  });

  final String teks;
  final Color warnaLatar;
  final Color warnaTeks;
  final IconData? ikon;

  /// Versi siap pakai untuk status berhasil (hijau).
  const Lencana.sukses({super.key, required this.teks, this.ikon})
    : warnaLatar = AppColors.suksesMuda,
      warnaTeks = AppColors.sukses;

  /// Versi siap pakai untuk status gagal (merah).
  const Lencana.bahaya({super.key, required this.teks, this.ikon})
    : warnaLatar = AppColors.bahayaMuda,
      warnaTeks = AppColors.bahaya;

  /// Versi siap pakai untuk peringatan/menunggu (oranye).
  const Lencana.peringatan({super.key, required this.teks, this.ikon})
    : warnaLatar = AppColors.aksenMuda,
      warnaTeks = AppColors.aksenTua;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warnaLatar,
        borderRadius: BorderRadius.circular(999), // 999 = ujung bulat penuh
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 13, color: warnaTeks),
            const SizedBox(width: 4),
          ],
          // Flexible + ellipsis: teks panjang dipotong "…" (tidak overflow).
          Flexible(
            child: Text(
              teks,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTeks.inter(
                11.5,
                tebal: FontWeight.w600,
                warna: warnaTeks,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
