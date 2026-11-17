import 'package:flutter/material.dart';

import '../../../models/pesanan_server.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';
import '../../../widgets/kartu_putih.dart';

/// Kartu "Detail Pesanan" untuk pesanan dari server: jadwal, pemesan,
/// metode, dan rincian harga (semua angka dari server).
class RincianPesananServer extends StatelessWidget {
  const RincianPesananServer({super.key, required this.pesanan});
  final PesananServer pesanan;

  @override
  Widget build(BuildContext context) {
    final p = pesanan;
    return KartuPutih(
      judul: tr('Detail Pesanan', 'Booking Details'),
      ikonJudul: Icons.receipt_long_outlined,
      child: Column(
        children: [
          BarisRincian(
            label: tr('Destinasi', 'Destination'),
            nilai: p.destinasi,
          ),
          BarisRincian(
            label: tr('Tanggal kunjungan', 'Visit date'),
            nilai: p.tanggalKunjungan == null
                ? p.tglKunjung
                : Format.tanggal(p.tanggalKunjungan!),
          ),
          BarisRincian(
            label: tr('Jumlah', 'People'),
            nilai: tr('${p.jumlah} orang', '${p.jumlah} people'),
          ),
          BarisRincian(label: tr('Pemesan', 'Booker'), nilai: p.nama),
          BarisRincian(label: tr('Metode', 'Method'), nilai: p.metode),
          BarisRincian(
            label: tr('Tanggal pesan', 'Booked on'),
            nilai: Format.tanggal(p.tglPesan),
          ),
          const Divider(height: 20),
          // Pesanan lama (dari admin/seeder) tidak punya rincian harga.
          if (p.hargaSatuan > 0) ...[
            BarisRincian(
              label: '${p.jumlah} × ${Format.rupiah(p.hargaSatuan)}',
              nilai: Format.rupiah(p.subtotal),
            ),
            if (p.kodePromo != null)
              BarisRincian(
                label: tr('Diskon ${p.kodePromo}', '${p.kodePromo} discount'),
                nilai: '−${Format.rupiah(p.diskon)}',
                warnaNilai: AppColors.sukses,
              ),
            BarisRincian(
              label: tr('Biaya admin', 'Admin fee'),
              nilai: p.biayaAdmin == 0
                  ? tr('Gratis', 'Free')
                  : Format.rupiah(p.biayaAdmin),
            ),
          ],
          BarisRincian(
            label: tr('Total', 'Total'),
            nilai: Format.rupiah(p.total),
            tebal: true,
          ),
        ],
      ),
    );
  }
}
