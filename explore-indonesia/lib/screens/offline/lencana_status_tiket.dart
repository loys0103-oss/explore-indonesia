import 'package:flutter/material.dart';

import '../../models/data_offline.dart';
import '../../theme/app_colors.dart';
import '../../utils/bahasa.dart';
import '../../widgets/lencana.dart';

/// Lencana status e-tiket tersimpan.
///
/// Isinya SELALU dari jawaban server yang terakhir (TiketOffline.berlaku dan
/// TiketOffline.status). Aplikasi tidak pernah menganggap tiket "Berlaku"
/// tanpa verifikasi server.
class LencanaStatusTiket extends StatelessWidget {
  const LencanaStatusTiket({super.key, required this.tiket});

  final TiketOffline tiket;

  @override
  Widget build(BuildContext context) {
    if (tiket.berlaku) {
      return Lencana(
        teks: tr('Berlaku', 'Valid'),
        warnaLatar: AppColors.suksesMuda,
        warnaTeks: AppColors.sukses,
        ikon: Icons.verified_outlined,
      );
    }
    if (tiket.status == 'Selesai') {
      return Lencana(
        teks: tr('Sudah digunakan', 'Already used'),
        warnaLatar: AppColors.abuBiru,
        warnaTeks: AppColors.teks,
        ikon: Icons.history,
      );
    }
    return Lencana.bahaya(
      teks: tiket.status.isEmpty
          ? tr('Tidak berlaku', 'Not valid')
          : tiket.status,
      ikon: Icons.block,
    );
  }
}
