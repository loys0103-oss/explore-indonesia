import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../utils/bahasa.dart';
import '../../../widgets/lencana.dart';

/// Status pesanan dari tabel `pemesanan` (sama dengan pilihan di admin):
/// Menunggu Pembayaran -> Menunggu Konfirmasi -> Dikonfirmasi -> Selesai,
/// atau Dibatalkan / Gagal.
String labelStatusServer(String status) => switch (status) {
  'Menunggu Pembayaran' => tr('Menunggu Pembayaran', 'Awaiting Payment'),
  'Menunggu Konfirmasi' => tr('Menunggu Konfirmasi', 'Awaiting Confirmation'),
  'Dikonfirmasi' => tr('Dikonfirmasi', 'Confirmed'),
  'Selesai' => tr('Selesai', 'Completed'),
  'Dibatalkan' => tr('Dibatalkan', 'Cancelled'),
  'Gagal' => tr('Gagal', 'Failed'),
  _ => status,
};

/// Lencana berwarna untuk status pesanan server.
class LencanaStatusServer extends StatelessWidget {
  const LencanaStatusServer(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (latar, teks) = switch (status) {
      'Menunggu Pembayaran' ||
      'Menunggu Konfirmasi' => (AppColors.aksenMuda, AppColors.aksenTua),
      'Dikonfirmasi' => (AppColors.suksesMuda, AppColors.sukses),
      'Selesai' => (AppColors.primerMuda, AppColors.primer),
      _ => (AppColors.bahayaMuda, AppColors.bahaya),
    };
    return Lencana(
      teks: labelStatusServer(status),
      warnaLatar: latar,
      warnaTeks: teks,
    );
  }
}
