import 'package:flutter/material.dart';

import '../../data/konten_tips.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../widgets/lencana.dart';
import '../../utils/bahasa.dart';

/// Halaman Tips Wisata Ramah Lingkungan (versi sederhana yang berfungsi),
/// mengikuti design/Wisata Ramah Lingkungan - Eksplore Indonesia.png.
///
/// Perbedaan dengan desain: tombol "Saya Berkomitmen (+20 poin)" dan
/// jumlah peserta tidak dibuat karena sistem poin belum ada.
class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Tips Wisata', 'Travel Tips'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          24,
        ),
        children: [
          // ---- Kartu pembuka hijau ----
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.sukses,
              borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Lencana(
                  teks: tr('KOMITMEN LESTARI', 'SUSTAINABLE PLEDGE'),
                  ikon: Icons.eco_outlined,
                  warnaLatar: AppColors.putih.withValues(alpha: 0.18),
                  warnaTeks: AppColors.putih,
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    'Jelajahi Indonesia, tinggalkan hanya jejak kaki',
                    'Explore Indonesia, leave only footprints',
                  ),
                  style: AppTeks.jakarta(
                    20,
                    tebal: FontWeight.w800,
                    warna: AppColors.putih,
                    tinggiBaris: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr(
                    'Bersama kita jaga keaslian dan kelestarian alam nusantara untuk generasi masa depan.',
                    'Together we protect the authenticity and nature of the archipelago for future generations.',
                  ),
                  style: AppTeks.jakarta(
                    13.5,
                    warna: AppColors.putih.withValues(alpha: 0.9),
                    tinggiBaris: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            tr(
              '${tipsRamahLingkungan.length} Prinsip Wisata Lestari',
              '${tipsRamahLingkungan.length} Sustainable Travel Principles',
            ),
            style: AppTeks.judulBagian,
          ),
          Text(
            tr(
              'Panduan sederhana menjaga keindahan alam dan kearifan nusantara',
              'Simple guidance to protect nature and local wisdom',
            ),
            style: AppTeks.kecil,
          ),
          const SizedBox(height: 12),
          for (final t in tipsRamahLingkungan) ...[
            _KartuTips(tips: t),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _KartuTips extends StatelessWidget {
  const _KartuTips({required this.tips});
  final TipsWisata tips;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.suksesMuda,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tips.ikon, color: AppColors.sukses),
              ),
              const Spacer(),
              Flexible(flex: 3, child: Lencana.sukses(teks: tips.label)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            tips.judul,
            style: AppTeks.jakarta(
              16,
              tebal: FontWeight.w800,
              warna: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(tips.isi, style: AppTeks.isi),
        ],
      ),
    );
  }
}
