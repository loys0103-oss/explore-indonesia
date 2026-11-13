import 'package:flutter/material.dart';

import '../../data/konten_onboarding.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';

/// Bagian teks satu slide: judul, deskripsi, lalu
/// - deretan chip fitur (slide 1 & 2), atau
/// - dua kotak metode pembayaran (slide 3).
class TeksSlideOnboarding extends StatelessWidget {
  const TeksSlideOnboarding({super.key, required this.slide});

  final SlideOnboarding slide;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            slide.judul,
            style: AppTeks.jakarta(
              26,
              tebal: FontWeight.w800,
              warna: AppColors.navy,
              tinggiBaris: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            slide.deskripsi,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTeks.jakarta(15, tinggiBaris: 1.55),
          ),
          const SizedBox(height: 16),
          if (slide.metodeBayar.isNotEmpty)
            Row(
              children: [
                for (var i = 0; i < slide.metodeBayar.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: _KotakMetode(slide.metodeBayar[i])),
                ],
              ],
            )
          else
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: slide.fitur.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => _ChipFitur(slide.fitur[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipFitur extends StatelessWidget {
  const _ChipFitur(this.fitur);
  final FiturSlide fitur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.latarLembut,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Icon(fitur.ikon, size: 16, color: AppColors.biruLautTua),
          const SizedBox(width: 6),
          Text(
            fitur.teks,
            style: AppTeks.jakarta(
              12.5,
              tebal: FontWeight.w600,
              warna: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _KotakMetode extends StatelessWidget {
  const _KotakMetode(this.metode);
  final FiturSlide metode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.latarLembut,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.biruLautMuda,
              shape: BoxShape.circle,
            ),
            child: Icon(metode.ikon, size: 18, color: AppColors.biruLautTua),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metode.teks,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(
                    13,
                    tebal: FontWeight.w700,
                    warna: AppColors.navy,
                  ),
                ),
                Text(
                  metode.keterangan,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.inter(10.5, warna: AppColors.teks),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
