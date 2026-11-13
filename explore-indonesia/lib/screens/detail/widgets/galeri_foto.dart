import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../widgets/gambar_wisata.dart';
import '../../../utils/bahasa.dart';

/// Galeri foto yang bisa digeser, dengan penghitung "1/2" di pojok
/// (design/DEtail Destinasi Bromo.png). Foto bisa diketuk untuk dilihat
/// layar penuh.
class GaleriFoto extends StatefulWidget {
  const GaleriFoto({super.key, required this.foto});

  final List<String> foto;

  @override
  State<GaleriFoto> createState() => _GaleriFotoState();
}

class _GaleriFotoState extends State<GaleriFoto> {
  int _aktif = 0;

  void _layarPenuh(int awal) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            PageView.builder(
              controller: PageController(initialPage: awal),
              itemCount: widget.foto.length,
              itemBuilder: (_, i) => InteractiveViewer(
                child: GambarWisata(url: widget.foto[i], fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: IconButton.filled(
                tooltip: tr('Tutup', 'Close'),
                style: IconButton.styleFrom(backgroundColor: Colors.white24),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: widget.foto.length,
          onPageChanged: (i) => setState(() => _aktif = i),
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => _layarPenuh(i),
            child: GambarWisata(url: widget.foto[i]),
          ),
        ),
        Positioned(
          right: 14,
          bottom: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.photo_library_outlined,
                  size: 14,
                  color: AppColors.putih,
                ),
                const SizedBox(width: 4),
                Text(
                  '${_aktif + 1}/${widget.foto.length}',
                  style: AppTeks.jakarta(
                    12,
                    tebal: FontWeight.w700,
                    warna: AppColors.putih,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
