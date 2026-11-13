import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Menampilkan foto wisata dari dua kemungkinan sumber:
/// - aset di dalam aplikasi (alamat diawali "assets/") -> data contoh sekarang
/// - internet (alamat diawali "http") -> nanti dari Supabase Storage lewat API
///
/// Kalau foto gagal dimuat (misal internet putus), yang tampil adalah
/// kotak abu-abu dengan ikon gambar, bukan layar error merah.
class GambarWisata extends StatelessWidget {
  const GambarWisata({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.radius = 0,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    Widget gambar;

    if (url.startsWith('http')) {
      gambar = Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        // Selama foto masih diunduh, tampilkan kotak polos.
        loadingBuilder: (context, child, progres) =>
            progres == null ? child : _kotakCadangan(memuat: true),
        errorBuilder: (context, error, stack) => _kotakCadangan(),
      );
    } else if (url.isNotEmpty) {
      gambar = Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stack) => _kotakCadangan(),
      );
    } else {
      gambar = _kotakCadangan();
    }

    // ClipRRect = "gunting" yang membuat sudut foto melengkung.
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: gambar,
    );
  }

  Widget _kotakCadangan({bool memuat = false}) {
    return Container(
      width: width,
      height: height,
      color: AppColors.primerMuda,
      alignment: Alignment.center,
      child: memuat
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.image_outlined, color: AppColors.pudar, size: 32),
    );
  }
}
