import 'package:flutter/material.dart';

import '../theme/app_teks.dart';

/// Baris "pertanyaan + tautan", misal: "Belum punya akun? **Daftar**".
///
/// Memakai Wrap (bukan Row), jadi kalau layar terlalu sempit, tautannya
/// otomatis turun ke baris berikutnya dan tidak terpotong (overflow).
class BarisTautan extends StatelessWidget {
  const BarisTautan({
    super.key,
    required this.pertanyaan,
    required this.tautan,
    required this.onTap,
    this.kecil = false,
  });

  final String pertanyaan;
  final String tautan;
  final VoidCallback? onTap; // null = tautan mati (misal saat memuat)
  final bool kecil;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(pertanyaan, style: kecil ? AppTeks.kecil : AppTeks.jakarta(14)),
        TextButton(onPressed: onTap, child: Text(tautan)),
      ],
    );
  }
}
