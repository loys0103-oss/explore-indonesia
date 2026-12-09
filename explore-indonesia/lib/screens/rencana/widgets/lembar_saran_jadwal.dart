import 'package:flutter/material.dart';

import '../../../data/rencana_repository.dart';
import '../../../data/saran_jadwal.dart';
import '../../../models/rencana_perjalanan.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';
import '../../../widgets/pesan_singkat.dart';
import '../../../widgets/tombol_utama.dart';

/// Lembar dari bawah berisi PRATINJAU saran jadwal otomatis.
/// Jadwal baru hanya dipakai kalau pengguna menekan "Terapkan Saran".
class LembarSaranJadwal extends StatelessWidget {
  const LembarSaranJadwal({super.key, required this.rencana});

  final RencanaPerjalanan rencana;

  static Future<void> buka(
    BuildContext context, {
    required RencanaPerjalanan rencana,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.putih,
    builder: (_) => LembarSaranJadwal(rencana: rencana),
  );

  Future<void> _terapkan(BuildContext context) async {
    await RencanaRepository.instance.terapkanSaranJadwal(rencana.id);
    if (!context.mounted) return;
    Navigator.pop(context);
    tampilkanPesan(
      context,
      tr('Jadwal disusun ulang otomatis', 'Schedule rearranged automatically'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saran = SaranJadwal.susun(rencana);
    final tidakBerubah = SaranJadwal.samaDenganSekarang(rencana, saran);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr('Saran Jadwal Otomatis', 'Automatic Schedule Suggestion'),
            style: AppTeks.judulBagian,
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'Destinasi di lokasi yang sama dikumpulkan di hari yang sama, lalu dibagi rata ke ${rencana.jumlahHari} hari. Biaya dan catatan tidak berubah.',
              'Places in the same location are grouped on the same day, then spread evenly over ${rencana.jumlahHari} days. Costs and notes stay the same.',
            ),
            style: AppTeks.kecil,
          ),
          const SizedBox(height: 16),
          for (var h = 1; h <= rencana.jumlahHari; h++)
            _PratinjauHari(
              rencana: rencana,
              hari: h,
              daftar: [
                for (final k in saran)
                  if (k.hari == h) k,
              ],
            ),
          const SizedBox(height: 8),
          if (tidakBerubah)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                tr(
                  'Jadwal Anda sudah sesuai saran.',
                  'Your schedule already matches the suggestion.',
                ),
                key: const ValueKey('saran-sudah-sesuai'),
                textAlign: TextAlign.center,
                style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
              ),
            ),
          TombolUtama(
            key: const ValueKey('terapkan-saran-jadwal'),
            label: tr('Terapkan Saran', 'Apply Suggestion'),
            onPressed: tidakBerubah ? null : () => _terapkan(context),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Batal', 'Cancel')),
          ),
        ],
      ),
    );
  }
}

class _PratinjauHari extends StatelessWidget {
  const _PratinjauHari({
    required this.rencana,
    required this.hari,
    required this.daftar,
  });

  final RencanaPerjalanan rencana;
  final int hari;
  final List<KunjunganRencana> daftar;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('pratinjau-hari-$hari'),
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.garis),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${tr('Hari', 'Day')} $hari • ${Format.tanggalPendek(rencana.tanggalHari(hari))}',
          style: AppTeks.jakarta(
            14,
            tebal: FontWeight.w800,
            warna: AppColors.navy,
          ),
        ),
        const SizedBox(height: 4),
        if (daftar.isEmpty)
          Text(
            tr('Hari bebas', 'Free day'),
            style: AppTeks.jakarta(13, warna: AppColors.pudar),
          )
        else
          for (var i = 0; i < daftar.length; i++)
            Text(
              '${i + 1}. ${daftar[i].namaWisata}'
              '${daftar[i].lokasi.isEmpty ? '' : ' (${daftar[i].lokasi})'}',
              style: AppTeks.jakarta(13, warna: AppColors.teks),
            ),
      ],
    ),
  );
}
