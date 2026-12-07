import 'package:flutter/material.dart';

import '../../../models/rencana_perjalanan.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';

/// Kartu "Perkiraan Biaya": tiket + transportasi + makan, dibandingkan
/// dengan anggaran per orang.
///
///   Tiket            Rp 150.000
///   Transportasi     Rp 300.000
///   Makan            Rp 200.000
///   ---------------------------
///   Per orang        Rp 650.000
///   Total (2 orang)  Rp 1.300.000
///   [██████████░░░░] Sisa anggaran Rp 350.000 / orang
class KartuAnggaran extends StatelessWidget {
  const KartuAnggaran({super.key, required this.rencana});

  final RencanaPerjalanan rencana;

  @override
  Widget build(BuildContext context) {
    final b = rencana.biaya;
    final warnaStatus = b.melebihiAnggaran ? AppColors.bahaya : AppColors.sukses;

    Widget baris(String label, int nilai, {bool tebal = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: tebal
                  ? AppTeks.subjudul
                  : AppTeks.jakarta(13.5, warna: AppColors.teks),
            ),
          ),
          Text(
            Format.rupiah(nilai),
            style: tebal
                ? AppTeks.harga
                : AppTeks.jakarta(
                    13.5,
                    tebal: FontWeight.w600,
                    warna: AppColors.navy,
                  ),
          ),
        ],
      ),
    );

    return Container(
      key: const ValueKey('kartu-anggaran'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('Perkiraan Biaya per Orang', 'Estimated Cost per Person'),
            style: AppTeks.subjudul,
          ),
          const SizedBox(height: 8),
          baris(tr('Tiket masuk', 'Entrance tickets'), b.tiket),
          baris(tr('Transportasi', 'Transport'), b.transportasi),
          baris(tr('Makan', 'Meals'), b.makan),
          const Divider(height: 20),
          baris(tr('Total per orang', 'Total per person'), b.totalPerOrang,
              tebal: true),
          if (b.jumlahOrang > 1)
            baris(
              tr(
                'Total ${b.jumlahOrang} orang',
                'Total for ${b.jumlahOrang} people',
              ),
              b.totalSemuaOrang,
            ),
          const SizedBox(height: 12),
          if (!b.adaAnggaran)
            Text(
              tr(
                'Isi anggaran per orang (tombol ubah di atas) untuk melihat sisa anggaran.',
                'Set a budget per person (edit button above) to see what is left.',
              ),
              style: AppTeks.kecil,
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: b.persenTerpakai.clamp(0, 1).toDouble(),
                minHeight: 8,
                color: warnaStatus,
                backgroundColor: AppColors.abuBiru,
                semanticsLabel: tr('Anggaran terpakai', 'Budget used'),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              b.melebihiAnggaran
                  ? tr(
                      'Melebihi anggaran ${Format.rupiah(-b.sisaPerOrang)} per orang',
                      'Over budget by ${Format.rupiah(-b.sisaPerOrang)} per person',
                    )
                  : tr(
                      'Sisa anggaran ${Format.rupiah(b.sisaPerOrang)} per orang',
                      '${Format.rupiah(b.sisaPerOrang)} per person left in budget',
                    ),
              style: AppTeks.jakarta(
                13,
                tebal: FontWeight.w700,
                warna: warnaStatus,
              ),
            ),
            Text(
              tr(
                'Anggaran ${Format.rupiah(b.anggaranPerOrang)} per orang',
                'Budget ${Format.rupiah(b.anggaranPerOrang)} per person',
              ),
              style: AppTeks.kecil,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            tr(
              'Hanya perkiraan. Harga tiket mengikuti data destinasi saat ditambahkan; transportasi dan makan diisi sendiri.',
              'Estimate only. Ticket prices follow the destination data when added; transport and meals are entered by you.',
            ),
            style: AppTeks.inter(11, warna: AppColors.pudar),
          ),
        ],
      ),
    );
  }
}
