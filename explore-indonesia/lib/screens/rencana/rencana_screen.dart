import 'package:flutter/material.dart';

import '../../data/rencana_repository.dart';
import '../../models/rencana_perjalanan.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/keadaan_kosong.dart';

/// Halaman "Rencana Perjalanan Saya": daftar semua rencana pengguna.
/// Dibuka dari menu Profil > Rencana Perjalanan.
class RencanaScreen extends StatelessWidget {
  const RencanaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = RencanaRepository.instance;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Rencana Perjalanan', 'Trip Plans'))),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final daftar = repo.daftar;
          if (daftar.isEmpty) {
            return KeadaanKosong(
              ikon: Icons.luggage_outlined,
              judul: tr('Belum ada rencana', 'No plans yet'),
              pesan: tr(
                'Buka halaman destinasi, lalu tekan "Tambah ke Rencana" untuk mulai menyusun perjalananmu.',
                'Open a destination, then tap "Add to Plan" to start planning your trip.',
              ),
              labelTombol: tr('Kembali', 'Back'),
              onTombol: () => Navigator.pop(context),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppUkuran.tepiHalaman),
            itemCount: daftar.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _KartuRencana(rencana: daftar[i]),
          );
        },
      ),
    );
  }
}

class _KartuRencana extends StatelessWidget {
  const _KartuRencana({required this.rencana});
  final RencanaPerjalanan rencana;

  @override
  Widget build(BuildContext context) {
    final foto = rencana.item.isEmpty ? '' : rencana.item.first.fotoUtama;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('kartu-rencana-${rencana.id}'),
          onTap: () => Navigator.pushNamed(
            context,
            Rute.detailRencana,
            arguments: rencana.id,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (foto.isNotEmpty)
                  GambarWisata(url: foto, width: 72, height: 72, radius: 14)
                else
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primerLembut,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.luggage_outlined,
                      color: AppColors.primer,
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rencana.judul, style: AppTeks.judulKartu),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          '${rencana.item.length} destinasi • dibuat ${Format.tanggalPendek(rencana.dibuatPada)}',
                          '${rencana.item.length} destinations • created ${Format.tanggalPendek(rencana.dibuatPada)}',
                        ),
                        style: AppTeks.kecil,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.pudar),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
