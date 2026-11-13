import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/bahasa.dart';

/// Tombol hati bulat putih di pojok foto (lihat design/Heart button.png):
/// - hati merah penuh  = sudah favorit
/// - hati bergaris abu = belum favorit
///
/// Widget ini hanya "tampilan". Apa yang terjadi saat ditekan
/// ditentukan oleh halaman lewat [onTap] (misal menyimpan ke favorit).
class TombolFavorit extends StatelessWidget {
  const TombolFavorit({
    super.key,
    required this.aktif,
    required this.onTap,
    this.ukuran = 36,
  });

  final bool aktif;
  final VoidCallback onTap;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.putih,
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: ukuran,
          height: ukuran,
          child: Icon(
            aktif ? Icons.favorite : Icons.favorite_border,
            size: ukuran * 0.55,
            color: aktif ? AppColors.favorit : AppColors.pudar,
            semanticLabel: aktif
                ? tr('Hapus dari favorit', 'Remove from favorites')
                : tr('Tambah ke favorit', 'Add to favorites'),
          ),
        ),
      ),
    );
  }
}
