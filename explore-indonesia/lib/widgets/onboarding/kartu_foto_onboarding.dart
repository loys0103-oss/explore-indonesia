import 'package:flutter/material.dart';

import '../../data/konten_onboarding.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../gambar_wisata.dart';
import '../tombol_favorit.dart';
import '../../utils/bahasa.dart';

/// Kartu foto besar satu slide onboarding (design/Onboarding.png):
///
///  ┌──────────────────────────────┐
///  │ (★ 4.9/5 • Favorit Wisatawan)│
///  │                              │
///  │          [foto besar]        │
///  │ ┌──────────────────────────┐ │
///  │ │ [ikon] Gunung Bromo  Tren│ │
///  │ │        ⌖ Jawa Timur, ID  │ │
///  │ └──────────────────────────┘ │
///  └──────────────────────────────┘
class KartuFotoOnboarding extends StatelessWidget {
  const KartuFotoOnboarding({super.key, required this.slide, this.onFavorit});

  final SlideOnboarding slide;

  /// Aksi tombol hati di kanan atas. null = tombol hati tidak ditampilkan.
  final VoidCallback? onFavorit;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GambarWisata(url: slide.foto),
          Positioned(left: 16, top: 16, child: _PilRating(slide.rating)),
          if (onFavorit != null)
            Positioned(
              right: 16,
              top: 14,
              child: TombolFavorit(aktif: false, ukuran: 40, onTap: onFavorit!),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _KartuInfo(slide: slide),
          ),
        ],
      ),
    );
  }
}

/// Pil putih "★ 4.9/5 • Favorit Wisatawan".
class _PilRating extends StatelessWidget {
  const _PilRating(this.rating);
  final String rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.putih.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 17, color: AppColors.bintang),
          const SizedBox(width: 4),
          Text(
            rating,
            style: AppTeks.jakarta(
              12.5,
              tebal: FontWeight.w700,
              warna: AppColors.navy,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.garis,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Text(
            tr('Favorit Wisatawan', 'Travelers Favorite'),
            style: AppTeks.jakarta(
              12,
              tebal: FontWeight.w700,
              warna: AppColors.biruLautTua,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu putih di bawah foto: ikon, nama tempat, lokasi, dan label.
class _KartuInfo extends StatelessWidget {
  const _KartuInfo({required this.slide});
  final SlideOnboarding slide;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.putih.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.biruLautMuda,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(slide.ikonTempat, color: AppColors.biruLautTua),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slide.namaTempat,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(
                    14.5,
                    tebal: FontWeight.w700,
                    warna: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.biruLautTua,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        slide.lokasi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTeks.jakarta(12.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.abuBiru,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              slide.labelSudut,
              style: AppTeks.jakarta(
                11.5,
                tebal: FontWeight.w700,
                warna: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
