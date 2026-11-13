import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import 'tombol_utama.dart';

/// Tampilan saat daftar masih kosong, misal "Belum ada pesanan".
/// Selalu disertai tombol yang membawa pengguna ke langkah berikutnya,
/// supaya pengguna tidak "buntu".
class KeadaanKosong extends StatelessWidget {
  const KeadaanKosong({
    super.key,
    required this.ikon,
    required this.judul,
    required this.pesan,
    this.labelTombol,
    this.onTombol,
  });

  final IconData ikon;
  final String judul;
  final String pesan;
  final String? labelTombol;
  final VoidCallback? onTombol;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.primerLembut,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: 40, color: AppColors.primer),
            ),
            const SizedBox(height: 20),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: AppTeks.judulBagian,
            ),
            const SizedBox(height: 8),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: AppTeks.jakarta(
                14,
                warna: AppColors.pudar,
                tinggiBaris: 1.5,
              ),
            ),
            if (labelTombol != null && onTombol != null) ...[
              const SizedBox(height: 24),
              // Lebar minimal 240, tapi boleh lebih lebar kalau tulisannya
              // panjang (supaya label tombol tidak terpotong "…").
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 240),
                child: TombolUtama(
                  label: labelTombol!,
                  ikon: Icons.arrow_forward,
                  ikonDiKanan: true,
                  onPressed: onTombol,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
