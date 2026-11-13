import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';

/// Penanda langkah "1 Data Pemesan — 2 Pembayaran — 3 E-Tiket"
/// (design/Konfirmasi Pemesanan.png).
class LangkahProses extends StatelessWidget {
  const LangkahProses({super.key, required this.aktif});

  /// 0 = Data Pemesan, 1 = Pembayaran, 2 = E-Tiket.
  final int aktif;

  // Getter (bukan const) supaya ikut bahasa yang dipilih.
  static List<String> get _langkah => [
    tr('Data Pemesan', 'Details'),
    tr('Pembayaran', 'Payment'),
    tr('E-Tiket', 'E-Ticket'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _langkah.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: i <= aktif ? AppColors.primer : AppColors.garis,
                ),
              ),
            _Titik(nomor: i + 1, label: _langkah[i], aktif: i <= aktif),
          ],
        ],
      ),
    );
  }
}

class _Titik extends StatelessWidget {
  const _Titik({required this.nomor, required this.label, required this.aktif});
  final int nomor;
  final String label;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: aktif ? AppColors.primer : AppColors.garis,
          child: Text(
            '$nomor',
            style: AppTeks.jakarta(
              12,
              tebal: FontWeight.w800,
              warna: aktif ? AppColors.putih : AppColors.teks,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: AppTeks.inter(
            10.5,
            tebal: aktif ? FontWeight.w700 : FontWeight.w400,
            warna: aktif ? AppColors.primer : AppColors.pudar,
          ),
        ),
      ],
    );
  }
}
