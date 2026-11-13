import 'package:flutter/material.dart';

import '../data/preferensi_repository.dart';
import '../models/preferensi.dart';
import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';
import '../utils/bahasa.dart';
import '../utils/format.dart';

/// Catatan di halaman transaksi (Booking, Konfirmasi) yang HANYA muncul
/// saat pengguna memilih tampilan USD: menjelaskan bahwa transaksi tetap
/// dalam Rupiah. Saat IDR dipilih, widget ini tidak menampilkan apa-apa.
class CatatanRupiah extends StatelessWidget {
  const CatatanRupiah({super.key, this.jarakBawah = 16});

  final double jarakBawah;

  @override
  Widget build(BuildContext context) {
    if (PreferensiRepository.instance.mataUang != MataUang.usd) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: jarakBawah),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primerMuda,
          borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.currency_exchange_rounded,
              size: 18,
              color: AppColors.primer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr(
                  'Transaksi diproses dalam Rupiah (IDR). Harga USD di halaman '
                      'wisata hanya perkiraan (Rp '
                      '${Format.angka(PreferensiRepository.rupiahPerUsd)} = '
                      'US\$1).',
                  'Transactions are processed in Rupiah (IDR). USD prices on '
                      'attraction pages are estimates only (Rp '
                      '${Format.angka(PreferensiRepository.rupiahPerUsd)} = '
                      'US\$1).',
                ),
                style: AppTeks.inter(12.5, warna: AppColors.navy),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
