import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../utils/bahasa.dart';

/// QR Code DEMO (paket qr_flutter).
///
/// PENTING: isi QR ini hanya teks bertanda "DEMO". QR ini BUKAN QRIS dan
/// BUKAN tiket resmi, sehingga tidak bisa dipakai untuk membayar atau
/// masuk ke lokasi wisata. Di atas QR selalu ada stempel "DEMO".
class QrDemo extends StatelessWidget {
  const QrDemo({
    super.key,
    required this.isi,
    this.ukuran = 190,
    this.keterangan,
  });

  final String isi;
  final double ukuran;

  /// Kosong = keterangan bawaan (mengikuti bahasa).
  final String? keterangan;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.putih,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.garis),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              QrImageView(
                data: isi,
                size: ukuran,
                backgroundColor: AppColors.putih,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: AppColors.navy,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: AppColors.navy,
                ),
                semanticsLabel: 'QR Code demo',
              ),
              // Stempel miring "DEMO" di tengah QR.
              Transform.rotate(
                angle: -0.35,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.putih.withValues(alpha: 0.9),
                    border: Border.all(color: AppColors.bahaya, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'DEMO',
                    style: AppTeks.jakarta(
                      22,
                      tebal: FontWeight.w800,
                      warna: AppColors.bahaya,
                    ).copyWith(letterSpacing: 3),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          keterangan ??
              tr(
                'QR DEMO – tidak berlaku untuk pemindaian resmi',
                'DEMO QR – not valid for official scanning',
              ),
          textAlign: TextAlign.center,
          style: AppTeks.inter(
            11.5,
            tebal: FontWeight.w600,
            warna: AppColors.bahaya,
          ),
        ),
      ],
    );
  }
}
