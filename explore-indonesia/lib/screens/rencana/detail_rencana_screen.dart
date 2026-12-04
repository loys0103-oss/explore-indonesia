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
import '../../widgets/pesan_singkat.dart';

/// Isi satu rencana perjalanan: daftar destinasi yang sudah ditambahkan.
///
/// Dibuka dengan id rencana:
///   Navigator.pushNamed(context, Rute.detailRencana, arguments: rencana.id);
class DetailRencanaScreen extends StatelessWidget {
  const DetailRencanaScreen({super.key});

  Future<void> _hapusRencana(
    BuildContext context,
    RencanaPerjalanan rencana,
  ) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Hapus rencana?', 'Delete plan?')),
        content: Text(
          tr(
            'Rencana "${rencana.judul}" akan dihapus.',
            'The plan "${rencana.judul}" will be deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Batal', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr('Hapus', 'Delete'),
              style: const TextStyle(color: AppColors.bahaya),
            ),
          ),
        ],
      ),
    );
    if (yakin != true || !context.mounted) return;
    await RencanaRepository.instance.hapusRencana(rencana.id);
    if (!context.mounted) return;
    tampilkanPesan(context, tr('Rencana dihapus.', 'Plan deleted.'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final argumen = ModalRoute.of(context)?.settings.arguments;
    final idRencana = argumen is int ? argumen : -1;
    final repo = RencanaRepository.instance;

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final rencana = repo.cari(idRencana);
        if (rencana == null) {
          return Scaffold(
            appBar: AppBar(),
            body: KeadaanKosong(
              ikon: Icons.search_off,
              judul: tr('Rencana tidak ditemukan', 'Plan not found'),
              pesan: tr(
                'Rencana ini mungkin sudah dihapus.',
                'This plan may have been deleted.',
              ),
              labelTombol: tr('Kembali', 'Back'),
              onTombol: () => Navigator.pop(context),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(rencana.judul),
            actions: [
              IconButton(
                key: const ValueKey('hapus-rencana'),
                tooltip: tr('Hapus rencana', 'Delete plan'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _hapusRencana(context, rencana),
              ),
            ],
          ),
          body: rencana.item.isEmpty
              ? KeadaanKosong(
                  ikon: Icons.place_outlined,
                  judul: tr('Belum ada destinasi', 'No destinations yet'),
                  pesan: tr(
                    'Tambahkan destinasi dari halaman detail wisata.',
                    'Add destinations from a destination page.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppUkuran.tepiHalaman),
                  itemCount: rencana.item.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) =>
                      _BarisDestinasi(rencana: rencana, item: rencana.item[i]),
                ),
        );
      },
    );
  }
}

class _BarisDestinasi extends StatelessWidget {
  const _BarisDestinasi({required this.rencana, required this.item});
  final RencanaPerjalanan rencana;
  final ItemRencana item;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        onTap: () =>
            Navigator.pushNamed(context, Rute.detail, arguments: item.wisataId),
        leading: GambarWisata(
          url: item.fotoUtama,
          width: 56,
          height: 56,
          radius: 10,
        ),
        title: Text(item.nama, style: AppTeks.judulKartu),
        subtitle: Text(
          '${item.lokasi}\n${tr('Tiket', 'Ticket')} ${item.hargaTiket == 0 ? tr('Gratis', 'Free') : Format.harga(item.hargaTiket)}',
          style: AppTeks.kecil,
        ),
        isThreeLine: true,
        trailing: IconButton(
          key: ValueKey('hapus-destinasi-${item.wisataId}'),
          tooltip: tr('Hapus dari rencana', 'Remove from plan'),
          icon: const Icon(Icons.close, color: AppColors.pudar),
          onPressed: () => RencanaRepository.instance.hapusDestinasi(
            rencana.id,
            item.wisataId,
          ),
        ),
      ),
    );
  }
}
