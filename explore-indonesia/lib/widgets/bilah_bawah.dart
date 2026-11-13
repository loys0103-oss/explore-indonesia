import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import 'tombol_utama.dart';

/// Bilah putih yang selalu menempel di bawah layar
/// (design/Sticky Bottom Booking Bar (Fixed Viewport Floating).png):
///
///   Tiket mulai               [ Pesan Tiket ]
///   Rp 75.000 /orang
///
/// Dipasang di Scaffold.bottomNavigationBar, sehingga TIDAK menutupi isi
/// halaman (isi halaman otomatis berakhir di atas bilah ini).
class BilahBawah extends StatelessWidget {
  const BilahBawah({
    super.key,
    required this.label,
    required this.nilai,
    required this.labelTombol,
    required this.onTombol,
    this.keterangan,
    this.ikonTombol = Icons.arrow_forward,
    this.sedangMemuat = false,
  });

  final String label; // "Tiket mulai" / "Total Pembayaran"
  final String nilai; // "Rp 75.000"
  final String? keterangan; // "/orang" atau "3 tiket"
  final String labelTombol;
  final IconData? ikonTombol; // null = tanpa ikon (untuk tulisan panjang)
  final VoidCallback? onTombol;
  final bool sedangMemuat;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppTeks.kecil),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(
                          text: nilai,
                          style: AppTeks.jakarta(
                            19,
                            tebal: FontWeight.w800,
                            warna: AppColors.primer,
                          ),
                          children: [
                            if (keterangan != null)
                              TextSpan(
                                text: ' $keterangan',
                                style: AppTeks.inter(12, warna: AppColors.teks),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Tombol mendapat 3 bagian lebar (angka total 2 bagian).
              Expanded(
                flex: 3,
                child: TombolUtama(
                  label: labelTombol,
                  ikon: ikonTombol,
                  ikonDiKanan: true,
                  sedangMemuat: sedangMemuat,
                  onPressed: onTombol,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
