import 'package:flutter/material.dart';

import '../../../models/metode_pembayaran.dart';
import '../../../models/pembayaran.dart';
import '../../../models/pemesanan.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/format.dart';
import '../../../utils/salin.dart';
import '../../../widgets/kartu_putih.dart';
import '../../../widgets/label_simulasi.dart';
import '../../../widgets/lencana.dart';
import '../../../widgets/tombol_utama.dart';
import 'judul_status.dart';
import '../../../utils/bahasa.dart';

/// Tampilan "Pembayaran Berhasil"
/// (design/Pembayaran Berhasil - E-Tiket Diterbitkan.png).
/// Hanya ditampilkan bila status pembayaran = berhasil.
class TampilanBerhasil extends StatelessWidget {
  const TampilanBerhasil({
    super.key,
    required this.pesanan,
    required this.pembayaran,
    required this.metode,
    required this.onLihatETiket,
    required this.onKeBeranda,
  });

  final Pemesanan pesanan;
  final Pembayaran pembayaran;
  final MetodePembayaran metode;
  final VoidCallback onLihatETiket;
  final VoidCallback onKeBeranda;

  @override
  Widget build(BuildContext context) {
    // Pengaman: kalau entah bagaimana status bukan berhasil, jangan
    // pernah menampilkan kata "Lunas".
    final lunas = pembayaran.sudahLunas;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulStatus(
          ikon: Icons.check_rounded,
          warna: AppColors.sukses,
          warnaLatar: AppColors.suksesMuda,
          label: metode.diLokasi
              ? tr(
                  'Dikonfirmasi Petugas (Simulasi)',
                  'Confirmed by Staff (Simulation)',
                )
              : tr(
                  'Transaksi Simulasi Berhasil',
                  'Simulated Transaction Successful',
                ),
          judul: tr('Pembayaran Berhasil!', 'Payment Successful!'),
          pesan: tr(
            'E-tiket kamu sudah terbit dan tersimpan di tab Pesanan.',
            'Your e-ticket has been issued and saved in the Bookings tab.',
          ),
        ),
        const SizedBox(height: 16),
        KartuPutih(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Kode Booking', 'Booking Code'), style: AppTeks.kecil),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      pesanan.kodeBooking,
                      style: AppTeks.jakarta(
                        22,
                        tebal: FontWeight.w800,
                        warna: AppColors.primer,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => salinTeks(
                      context,
                      pesanan.kodeBooking,
                      pesan: tr('Kode booking disalin', 'Booking code copied'),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: Text(tr('Salin', 'Copy')),
                  ),
                ],
              ),
              const Divider(height: 22),
              BarisRincian(
                label: tr('Destinasi', 'Destination'),
                nilai: pesanan.namaWisata,
              ),
              BarisRincian(
                label: tr('Tanggal kunjungan', 'Visit date'),
                nilai: Format.tanggal(pesanan.tanggalKunjungan),
              ),
              BarisRincian(
                label: tr('Tiket', 'Tickets'),
                nilai: pesanan.ringkasanTampil,
              ),
              BarisRincian(
                label: tr('Metode', 'Method'),
                nilai: teksData(metode.nama, metode.namaEn),
              ),
              if (pembayaran.dibayarPada != null)
                BarisRincian(
                  label: tr('Waktu pelunasan', 'Paid at'),
                  nilai: Format.tanggalJam(pembayaran.dibayarPada!),
                ),
              BarisRincian(
                label: 'Status',
                nilai: '',
                widgetNilai: lunas
                    ? Lencana.sukses(
                        teks: tr('Lunas', 'Paid'),
                        ikon: Icons.check,
                      )
                    : Lencana.peringatan(teks: tr('Menunggu', 'Waiting')),
              ),
              const Divider(height: 22),
              BarisRincian(
                label: tr('Total Pembayaran', 'Total Payment'),
                nilai: Format.rupiah(pembayaran.jumlah),
                tebal: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LabelSimulasi(
          pesan: tr(
            'Status lunas ini hasil simulasi lokal, bukan transaksi bank.',
            'This paid status is a local simulation, not a bank transaction.',
          ),
        ),
        const SizedBox(height: 20),
        TombolUtama(
          label: tr('Lihat E-Tiket', 'View E-Ticket'),
          ikon: Icons.confirmation_number_outlined,
          onPressed: lunas ? onLihatETiket : null,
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
