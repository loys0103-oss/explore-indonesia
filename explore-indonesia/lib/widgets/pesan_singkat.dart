import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Menampilkan pesan singkat di bawah layar (SnackBar), misalnya
/// "Ditambahkan ke favorit". Pesan lama langsung diganti pesan baru.
///
/// Contoh: `tampilkanPesan(context, 'Berhasil disimpan');`
void tampilkanPesan(BuildContext context, String teks, {bool gagal = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: gagal ? AppColors.bahaya : AppColors.navy,
        duration: const Duration(seconds: 2),
      ),
    );
}
