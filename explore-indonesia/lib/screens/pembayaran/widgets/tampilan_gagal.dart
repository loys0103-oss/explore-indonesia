import 'package:flutter/material.dart';

import '../../../models/metode_pembayaran.dart';
import '../../../models/pembayaran.dart';
import '../../../models/pemesanan.dart';
import '../../../models/status.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/format.dart';
import '../../../widgets/kartu_putih.dart';
import '../../../widgets/lencana.dart';
import '../../../widgets/tombol_utama.dart';
import 'judul_status.dart';
import '../../../utils/bahasa.dart';

/// Tampilan "Pembayaran Gagal" atau "Kedaluwarsa"
/// (design/Pembayaran Gagal - Tiket Manado Bunaken.png).
class TampilanGagal extends StatelessWidget {
  const TampilanGagal({
    super.key,
    required this.pesanan,
    required this.pembayaran,
    required this.metode,
    required this.onCobaLagi,
    required this.onKeBeranda,
  });

  final Pemesanan pesanan;
  final Pembayaran pembayaran;
  final MetodePembayaran metode;
  final VoidCallback onCobaLagi;
  final VoidCallback onKeBeranda;

  @override
  Widget build(BuildContext context) {
    final kedaluwarsa = pembayaran.status == StatusPembayaran.kedaluwarsa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulStatus(
          ikon: Icons.close_rounded,
          warna: AppColors.bahaya,
          warnaLatar: AppColors.bahayaMuda,
          label: kedaluwarsa
              ? tr('Melewati Batas Waktu', 'Past the Deadline')
              : tr('Transaksi Belum Berhasil', 'Transaction Not Completed'),
          judul: kedaluwarsa
              ? tr('Pembayaran Kedaluwarsa', 'Payment Expired')
              : tr('Pembayaran Gagal', 'Payment Failed'),
          pesan: kedaluwarsa
              ? tr(
                  'Batas waktu pembayaran sudah habis. Kamu bisa membuat tagihan baru dengan metode yang sama atau berbeda.',
                  'The payment deadline has passed. You can create a new bill with the same or a different method.',
                )
              : tr(
                  'Maaf, pembayaranmu belum berhasil diproses. Silakan coba lagi atau ganti metode pembayaran.',
                  'Sorry, your payment could not be processed. Please try again or choose another payment method.',
                ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primerMuda,
            borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: AppColors.primer),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(
                    'Pesananmu masih tersimpan dengan status "${pesanan.status.labelTampil}". Tidak ada tiket yang terbit sampai pembayaran berhasil.',
                    'Your booking is still saved with status "${pesanan.status.labelTampil}". No ticket is issued until the payment succeeds.',
                  ),
                  style: AppTeks.jakarta(13, tinggiBaris: 1.45),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KartuPutih(
          child: Column(
            children: [
              BarisRincian(
                label: tr('Kode booking', 'Booking code'),
                nilai: pesanan.kodeBooking,
              ),
              BarisRincian(
                label: tr('Destinasi', 'Destination'),
                nilai: pesanan.namaWisata,
              ),
              BarisRincian(
                label: tr('Tanggal kunjungan', 'Visit date'),
                nilai: Format.tanggalPendek(pesanan.tanggalKunjungan),
              ),
              BarisRincian(
                label: tr('Metode', 'Method'),
                nilai: teksData(metode.nama, metode.namaEn),
              ),
              BarisRincian(
                label: 'Status',
                nilai: '',
                widgetNilai: Lencana.bahaya(
                  teks: kedaluwarsa
                      ? tr('Kedaluwarsa', 'Expired')
                      : tr('Gagal', 'Failed'),
                ),
              ),
              const Divider(height: 22),
              BarisRincian(
                label: tr('Total Tagihan', 'Amount Due'),
                nilai: Format.rupiah(pembayaran.jumlah),
                tebal: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KartuPutih(
          judul: tr('Kemungkinan Penyebab', 'Possible Causes'),
          ikonJudul: Icons.help_outline,
          child: Column(
            children: [
              for (final (ikon, teks) in [
                (
                  Icons.account_balance_wallet_outlined,
                  tr('Saldo tidak mencukupi', 'Insufficient balance'),
                ),
                (
                  Icons.wifi_off_rounded,
                  tr(
                    'Koneksi terputus saat transaksi',
                    'Connection lost during the transaction',
                  ),
                ),
                (
                  Icons.timer_off_outlined,
                  tr(
                    'Melewati batas waktu pembayaran',
                    'Payment deadline passed',
                  ),
                ),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(ikon, size: 18, color: AppColors.pudar),
                      const SizedBox(width: 10),
                      Expanded(child: Text(teks, style: AppTeks.jakarta(13))),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TombolUtama(
          label: tr('Coba Bayar Lagi', 'Try Paying Again'),
          ikon: Icons.refresh_rounded,
          onPressed: onCobaLagi,
        ),
        const SizedBox(height: 10),
        TombolUtama(
          label: tr('Kembali ke Beranda', 'Back to Home'),
          ikon: Icons.home_outlined,
          gaya: GayaTombol.sekunder,
          onPressed: onKeBeranda,
        ),
      ],
    );
  }
}
