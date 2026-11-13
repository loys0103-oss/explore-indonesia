import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';

/// Catatan FALLBACK saat English dipilih tetapi data dari server belum
/// punya terjemahan: teks ditampilkan dalam bahasa aslinya (Indonesia),
/// bukan diterjemahkan sembarangan oleh aplikasi.
///
/// Tidak menampilkan apa-apa kalau [tampil] = false.
class CatatanBahasaAsli extends StatelessWidget {
  const CatatanBahasaAsli({
    super.key,
    required this.tampil,
    this.teks =
        'Some content is shown in its original language (Indonesian) '
        'because an English version is not yet available from the server.',
    this.jarakBawah = 12,
  });

  final bool tampil;
  final String teks;
  final double jarakBawah;

  @override
  Widget build(BuildContext context) {
    if (!tampil) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: jarakBawah),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.latarLembut,
          borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.translate_rounded,
              size: 16,
              color: AppColors.teks,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                teks,
                style: AppTeks.inter(12, warna: AppColors.teks),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
