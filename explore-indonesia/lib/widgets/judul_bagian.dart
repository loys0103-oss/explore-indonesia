import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';

/// Judul untuk satu bagian halaman, misalnya di Beranda:
///
///   Destinasi Populer                     Lihat Semua >
///   Tempat paling dicari minggu ini
class JudulBagian extends StatelessWidget {
  const JudulBagian({
    super.key,
    required this.judul,
    this.subjudul,
    this.teksAksi,
    this.onAksi,
  });

  final String judul;
  final String? subjudul;
  final String? teksAksi; // misal "Lihat Semua"
  final VoidCallback? onAksi; // wajib diisi kalau teksAksi diisi

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: AppTeks.judulBagian),
              if (subjudul != null) Text(subjudul!, style: AppTeks.kecil),
            ],
          ),
        ),
        if (teksAksi != null && onAksi != null)
          TextButton(
            onPressed: onAksi,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 32),
              textStyle: AppTeks.jakarta(13, tebal: FontWeight.w700),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(teksAksi!),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.primer,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
