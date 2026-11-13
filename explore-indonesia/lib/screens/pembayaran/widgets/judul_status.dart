import 'package:flutter/material.dart';

import '../../../theme/app_teks.dart';
import '../../../widgets/lencana.dart';

/// Lingkaran ikon besar + label kecil + judul + pesan, untuk halaman
/// status pembayaran berhasil / gagal.
class JudulStatus extends StatelessWidget {
  const JudulStatus({
    super.key,
    required this.ikon,
    required this.warna,
    required this.warnaLatar,
    required this.label,
    required this.judul,
    required this.pesan,
  });

  final IconData ikon;
  final Color warna;
  final Color warnaLatar;
  final String label;
  final String judul;
  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(color: warnaLatar, shape: BoxShape.circle),
          child: Center(
            child: CircleAvatar(
              radius: 34,
              backgroundColor: warna,
              child: Icon(ikon, size: 38, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Lencana(teks: label, warnaLatar: warnaLatar, warnaTeks: warna),
        const SizedBox(height: 8),
        Text(judul, textAlign: TextAlign.center, style: AppTeks.judulBesar),
        const SizedBox(height: 6),
        Text(pesan, textAlign: TextAlign.center, style: AppTeks.isi),
      ],
    );
  }
}
