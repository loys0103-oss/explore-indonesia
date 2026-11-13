import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../utils/bahasa.dart';

/// Pita oranye "MODE SIMULASI" yang tampil di semua halaman pembayaran.
/// Mengingatkan bahwa belum ada payment gateway dan tidak ada uang
/// sungguhan yang berpindah.
class LabelSimulasi extends StatelessWidget {
  const LabelSimulasi({super.key, this.pesan});

  /// Kosong = pesan bawaan (mengikuti bahasa).
  final String? pesan;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.aksenMuda,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.aksen.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.science_outlined,
            size: 18,
            color: AppColors.aksenTua,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: tr('MODE SIMULASI. ', 'SIMULATION MODE. '),
                    style: AppTeks.jakarta(
                      12.5,
                      tebal: FontWeight.w800,
                      warna: AppColors.aksenTua,
                    ),
                  ),
                  TextSpan(
                    text:
                        pesan ??
                        tr(
                          'Belum terhubung ke payment gateway. Tidak ada uang '
                              'sungguhan yang ditarik.',
                          'Not connected to a payment gateway yet. No real '
                              'money is charged.',
                        ),
                    style: AppTeks.inter(12, warna: AppColors.aksenTua),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
