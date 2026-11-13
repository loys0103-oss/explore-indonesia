import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../utils/bahasa.dart';

/// Tiga titik penanda slide. Titik aktif berubah menjadi garis panjang
/// (design/Onboarding.png). Titik bisa diklik untuk lompat ke slide itu.
class IndikatorHalaman extends StatelessWidget {
  const IndikatorHalaman({
    super.key,
    required this.jumlah,
    required this.aktif,
    required this.onPilih,
    this.warnaAktif = AppColors.biruLaut,
  });

  final int jumlah;
  final int aktif;
  final ValueChanged<int> onPilih;
  final Color warnaAktif;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < jumlah; i++)
          GestureDetector(
            onTap: () => onPilih(i),
            child: Semantics(
              label: tr(
                'Slide ${i + 1} dari $jumlah',
                'Slide ${i + 1} of $jumlah',
              ),
              selected: i == aktif,
              button: true,
              // Area sentuh dibuat lebih besar dari titiknya.
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.only(right: 6),
                  width: i == aktif ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == aktif ? warnaAktif : AppColors.garis,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
