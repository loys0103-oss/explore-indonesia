import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';

/// Kartu putih bersudut bulat dengan bayangan lembut, opsional berjudul.
/// Dipakai berulang di Booking, Konfirmasi, Pembayaran, dan E-Tiket.
class KartuPutih extends StatelessWidget {
  const KartuPutih({
    super.key,
    required this.child,
    this.judul,
    this.ikonJudul,
    this.aksi,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final String? judul;
  final IconData? ikonJudul;
  final Widget? aksi; // widget kecil di kanan judul, misal tombol "Ubah"
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (judul != null) ...[
            Row(
              children: [
                if (ikonJudul != null) ...[
                  Icon(ikonJudul, size: 20, color: AppColors.primer),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    judul!,
                    style: AppTeks.jakarta(
                      16,
                      tebal: FontWeight.w800,
                      warna: AppColors.navy,
                    ),
                  ),
                ),
                ?aksi,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

/// Satu baris rincian "label ........ nilai", misal "2x Tiket Dewasa  Rp 700.000".
class BarisRincian extends StatelessWidget {
  const BarisRincian({
    super.key,
    required this.label,
    required this.nilai,
    this.tebal = false,
    this.warnaNilai,
    this.widgetNilai,
  });

  final String label;
  final String nilai;
  final bool tebal;
  final Color? warnaNilai;
  final Widget? widgetNilai; // ganti teks nilai dengan widget (misal lencana)

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      // LayoutBuilder = "bertanya" berapa lebar ruang yang tersedia.
      child: LayoutBuilder(builder: (context, ruang) => _baris(ruang.maxWidth)),
    );
  }

  Widget _baris(double lebarMaks) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label mengisi sisa ruang; nilai selebar isinya (maks. 60%),
        // sehingga nilai selalu rata kanan dan tidak terpotong.
        Expanded(
          child: Text(
            label,
            style: AppTeks.jakarta(
              tebal ? 15 : 13.5,
              tebal: tebal ? FontWeight.w800 : FontWeight.w400,
              warna: tebal ? AppColors.navy : AppColors.teks,
            ),
          ),
        ),
        const SizedBox(width: 12),
        if (widgetNilai != null)
          widgetNilai!
        else
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: lebarMaks * 0.6),
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: AppTeks.jakarta(
                tebal ? 18 : 13.5,
                tebal: tebal ? FontWeight.w800 : FontWeight.w600,
                warna:
                    warnaNilai ?? (tebal ? AppColors.primer : AppColors.navy),
              ),
            ),
          ),
      ],
    );
  }
}
