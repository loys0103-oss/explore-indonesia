import 'package:flutter/material.dart';

import '../../../models/pembayaran.dart';
import '../../../models/pemesanan.dart';
import '../../../models/status.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/lencana.dart';
import '../../../utils/bahasa.dart';

/// Label status pesanan yang SAMA di kartu daftar dan halaman detail,
/// supaya status selalu konsisten.
///
/// Aturan penting: "Lunas" hanya muncul kalau pesanan berstatus aktif
/// (artinya pembayaran sudah berhasil).
class LencanaStatusPesanan extends StatelessWidget {
  const LencanaStatusPesanan({
    super.key,
    required this.pesanan,
    required this.pembayaran,
  });

  final Pemesanan pesanan;
  final Pembayaran? pembayaran;

  @override
  Widget build(BuildContext context) {
    switch (pesanan.status) {
      case StatusPemesanan.aktif:
        return Lencana.sukses(
          teks: tr('Lunas • Siap Digunakan', 'Paid • Ready to Use'),
          ikon: Icons.check_circle_outline,
        );
      case StatusPemesanan.menungguPembayaran:
        return switch (pembayaran?.status) {
          null => Lencana.peringatan(
            teks: tr('Belum Pilih Metode Bayar', 'No Payment Method Yet'),
            ikon: Icons.payments_outlined,
          ),
          StatusPembayaran.menunggu => Lencana.peringatan(
            teks: tr('Menunggu Pembayaran', 'Awaiting Payment'),
            ikon: Icons.timer_outlined,
          ),
          _ => Lencana.bahaya(
            teks: tr(
              'Pembayaran Gagal • Bayar Ulang',
              'Payment Failed • Pay Again',
            ),
            ikon: Icons.error_outline,
          ),
        };
      case StatusPemesanan.selesai:
        return Lencana(
          teks: tr('Selesai', 'Completed'),
          ikon: Icons.task_alt,
          warnaLatar: AppColors.latarLembut,
          warnaTeks: AppColors.teks,
        );
      case StatusPemesanan.dibatalkan:
        return Lencana.bahaya(
          teks: tr('Dibatalkan', 'Cancelled'),
          ikon: Icons.block_outlined,
        );
      case StatusPemesanan.gagal:
        return Lencana.bahaya(
          teks: tr('Gagal • Tidak Dibayar', 'Failed • Not Paid'),
          ikon: Icons.cancel_outlined,
        );
    }
  }
}
