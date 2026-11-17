import 'package:flutter/material.dart';

import '../../models/pesanan_server.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/lencana.dart';

/// Halaman "Pesanan berhasil dibuat" (Langkah 7 Bagian A).
///
/// Dibuka setelah server menyimpan pesanan. Argumen: [PesananServer].
/// Semua angka di sini berasal dari server.
class PesananDibuatScreen extends StatelessWidget {
  const PesananDibuatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = ModalRoute.of(context)?.settings.arguments;
    if (p is! PesananServer) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            tr('Data pesanan tidak ditemukan.', 'Booking data not found.'),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Pesanan Dibuat', 'Booking Placed')),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          12,
          AppUkuran.tepiHalaman,
          24,
        ),
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 72,
            color: AppColors.sukses,
          ),
          const SizedBox(height: 10),
          Text(
            tr('Pesanan berhasil dibuat!', 'Booking placed!'),
            textAlign: TextAlign.center,
            style: AppTeks.jakarta(
              20,
              tebal: FontWeight.w800,
              warna: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              'Silakan bayar ${Format.rupiah(p.total)} melalui ${p.metode}.',
              'Please pay ${Format.rupiah(p.total)} via ${p.metode}.',
            ),
            textAlign: TextAlign.center,
            style: AppTeks.jakarta(14, warna: AppColors.teks),
          ),
          const SizedBox(height: 18),
          KartuPutih(
            judul: tr('Kode Booking', 'Booking Code'),
            ikonJudul: Icons.confirmation_number_outlined,
            aksi: TextButton.icon(
              onPressed: () => salinTeks(
                context,
                p.kode,
                pesan: tr('Kode booking disalin.', 'Booking code copied.'),
              ),
              icon: const Icon(Icons.copy, size: 16),
              label: Text(tr('Salin', 'Copy')),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    p.kode,
                    style: AppTeks.jakarta(
                      18,
                      tebal: FontWeight.w800,
                      warna: AppColors.primer,
                    ),
                  ),
                ),
                Lencana(teks: p.status),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KartuPutih(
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
                const Divider(height: 20),
                BarisRincian(
                  label: tr(
                    '${p.jumlah} × ${Format.rupiah(p.hargaSatuan)}',
                    '${p.jumlah} × ${Format.rupiah(p.hargaSatuan)}',
                  ),
                  nilai: Format.rupiah(p.subtotal),
                ),
                if (p.kodePromo != null)
                  BarisRincian(
                    label: tr(
                      'Diskon ${p.kodePromo}',
                      '${p.kodePromo} discount',
                    ),
                    nilai: '−${Format.rupiah(p.diskon)}',
                    warnaNilai: AppColors.sukses,
                  ),
                BarisRincian(
                  label: tr('Biaya admin', 'Admin fee'),
                  nilai: p.biayaAdmin == 0
                      ? tr('Gratis', 'Free')
                      : Format.rupiah(p.biayaAdmin),
                ),
                BarisRincian(
                  label: tr('Total', 'Total'),
                  nilai: Format.rupiah(p.total),
                  tebal: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              Rute.beranda,
              (_) => false,
            ),
            child: Text(tr('Kembali ke Beranda', 'Back to Home')),
          ),
        ],
      ),
    );
  }
}
