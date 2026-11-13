import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../widgets/gambar_wisata.dart';
import '../../../widgets/lencana.dart';
import '../../../utils/bahasa.dart';

/// Kartu "Wisata Ramah Lingkungan" di bagian bawah Beranda
/// (design/home.png: "Panduan Wisata Ramah Lingkungan").
/// Tombol "Lihat Tips" membuka halaman Tips Wisata.
class KartuRamahLingkungan extends StatelessWidget {
  const KartuRamahLingkungan({super.key, required this.onLihatTips});

  final VoidCallback onLihatTips;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Row(
        children: [
          // Gambar pendukung: hutan pinus (foto contoh yang sudah ada).
          const GambarWisata(
            url: 'assets/images/contoh/hutan_pinus_mangunan.jpg',
            width: 84,
            height: 104,
            radius: AppUkuran.sudutSedang,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Lencana.sukses(
                  teks: 'Eco-Travel',
                  ikon: Icons.eco_outlined,
                ),
                const SizedBox(height: 6),
                Text(
                  tr('Wisata Ramah Lingkungan', 'Eco-Friendly Travel'),
                  style: AppTeks.jakarta(
                    16,
                    tebal: FontWeight.w800,
                    warna: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr(
                    'Tips sederhana menjaga kelestarian alam saat berlibur.',
                    'Simple tips to protect nature while traveling.',
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(12.5, tinggiBaris: 1.4),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onLihatTips,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tr('Lihat Tips', 'See Tips')),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
