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
import 'widgets/rincian_pesanan_server.dart';
import 'widgets/status_server.dart';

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
                LencanaStatusServer(p.status),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RincianPesananServer(pesanan: p),
          const SizedBox(height: 20),
          // Ke Detail Pesanan: di sana ada tombol "Saya sudah bayar".
          FilledButton.icon(
            onPressed: () => Navigator.pushReplacementNamed(
              context,
              Rute.detailPesananServer,
              arguments: p,
            ),
            icon: const Icon(Icons.payments_outlined),
            label: Text(tr('Lihat Pesanan & Bayar', 'View Booking & Pay')),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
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
