import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_ukuran.dart';

/// Jenis tampilan tombol.
enum GayaTombol {
  utama, // biru penuh, teks putih (misal "Login", "Pesan Tiket")
  sekunder, // biru muda, teks biru (misal "Beli Nanti", "Detail")
  bahaya, // merah, teks putih (misal "Ya, Keluar")
  garis, // putih bergaris (misal "Batal")
  laut, // biru laut terang, teks putih (tombol Onboarding sesuai desain)
}

/// Tombol besar yang dipakai di seluruh aplikasi.
///
/// Contoh pemakaian:
/// ```dart
/// TombolUtama(label: 'Login', onPressed: () { ... })
/// ```
/// Kalau [sedangMemuat] = true, tombol menampilkan lingkaran berputar
/// dan tidak bisa ditekan (mencegah pesanan terkirim dua kali).
class TombolUtama extends StatelessWidget {
  const TombolUtama({
    super.key,
    required this.label,
    required this.onPressed,
    this.ikon,
    this.ikonDiKanan = false,
    this.sedangMemuat = false,
    this.gaya = GayaTombol.utama,
  });

  final String label;
  final VoidCallback? onPressed; // null = tombol nonaktif (abu-abu)
  final IconData? ikon;
  final bool ikonDiKanan; // true untuk panah "Mulai Berpetualang ->"
  final bool sedangMemuat;
  final GayaTombol gaya;

  @override
  Widget build(BuildContext context) {
    final (latar, teks) = switch (gaya) {
      GayaTombol.utama => (AppColors.primer, AppColors.putih),
      GayaTombol.sekunder => (AppColors.primerMuda, AppColors.primer),
      GayaTombol.bahaya => (AppColors.bahaya, AppColors.putih),
      GayaTombol.garis => (AppColors.putih, AppColors.navy),
      GayaTombol.laut => (AppColors.biruLaut, AppColors.putih),
    };

    final isi = sedangMemuat
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: teks),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ikon != null && !ikonDiKanan) ...[
                Icon(ikon, size: 20),
                const SizedBox(width: 8),
              ],
              // Tulisan panjang mengecil sedikit (tidak dipotong "…").
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, maxLines: 1),
                ),
              ),
              if (ikon != null && ikonDiKanan) ...[
                const SizedBox(width: 8),
                Icon(ikon, size: 20),
              ],
            ],
          );

    return ElevatedButton(
      // Saat memuat, tombol dimatikan dengan memberi onPressed = null.
      onPressed: sedangMemuat ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: latar,
        foregroundColor: teks,
        // Saat memuat, warna tetap sama (bukan abu-abu) supaya tidak berkedip.
        disabledBackgroundColor: sedangMemuat ? latar : AppColors.garis,
        disabledForegroundColor: sedangMemuat ? teks : AppColors.pudar,
        side: gaya == GayaTombol.garis
            ? const BorderSide(color: AppColors.garis)
            : null,
        // Jarak kiri-kanan isi tombol, supaya tombol yang lebarnya mengikuti
        // isi (misal di KeadaanKosong) tetap lega.
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        ),
      ),
      child: isi,
    );
  }
}
