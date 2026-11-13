import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Kotak centang + tulisan di sebelahnya, misal "☐ Ingat saya".
///
/// Tulisannya juga bisa diklik untuk mencentang (lebih mudah di HP).
/// [label] berupa widget, jadi bisa berisi link (misal "Ketentuan & Privasi").
class KotakCentang extends StatelessWidget {
  const KotakCentang({
    super.key,
    required this.nilai,
    required this.onChanged,
    required this.label,
    this.error = false,
  });

  final bool nilai;
  final ValueChanged<bool> onChanged;
  final Widget label;

  /// true = garis kotak merah (misal belum menyetujui S&K saat Daftar).
  final bool error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!nilai),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: nilai,
                onChanged: (v) => onChanged(v ?? false),
                activeColor: AppColors.primer,
                side: BorderSide(
                  color: error ? AppColors.bahaya : AppColors.pudar,
                  width: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: label,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
