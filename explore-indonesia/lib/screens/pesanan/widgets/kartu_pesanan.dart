import 'package:flutter/material.dart';

import '../../../models/pembayaran.dart';
import '../../../models/pemesanan.dart';
import '../../../models/status.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/format.dart';
import '../../../widgets/gambar_wisata.dart';
import 'lencana_status_pesanan.dart';
import '../../../utils/bahasa.dart';

/// Kartu satu pesanan di halaman Pesanan Saya (design/My Bookings.png).
///
///  #EXP-2026-00001                [status]
///  [foto]  Raja Ampat
///          📅 Kamis, 12 Nov 2026
///          🎫 3 tiket (2 Dewasa, 1 Anak-anak)
///          Total Bayar          Rp 875.000
///  [ Aksi utama ]  [ Lihat Detail ]
class KartuPesanan extends StatelessWidget {
  const KartuPesanan({
    super.key,
    required this.pesanan,
    required this.pembayaran,
    required this.onDetail,
    required this.onAksiUtama,
  });

  final Pemesanan pesanan;
  final Pembayaran? pembayaran;
  final VoidCallback onDetail;

  /// Aksi sesuai status: Bayar Sekarang / Lihat E-Tiket / Pesan Lagi.
  final VoidCallback onAksiUtama;

  (String, IconData) get _aksiUtama => switch (pesanan.status) {
    StatusPemesanan.menungguPembayaran => (
      tr('Bayar Sekarang', 'Pay Now'),
      Icons.account_balance_wallet_outlined,
    ),
    StatusPemesanan.aktif => (
      tr('Lihat E-Tiket', 'View E-Ticket'),
      Icons.qr_code_2_rounded,
    ),
    _ => (tr('Pesan Lagi', 'Book Again'), Icons.replay_rounded),
  };

  String get _labelTotal => switch (pesanan.status) {
    StatusPemesanan.menungguPembayaran => tr('Total Tagihan', 'Amount Due'),
    StatusPemesanan.aktif ||
    StatusPemesanan.selesai => tr('Total Bayar', 'Total Paid'),
    _ => tr('Total Pesanan', 'Booking Total'),
  };

  @override
  Widget build(BuildContext context) {
    final p = pesanan;
    final (labelAksi, ikonAksi) = _aksiUtama;
    final redup =
        p.status == StatusPemesanan.dibatalkan ||
        p.status == StatusPemesanan.gagal;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
          onTap: onDetail,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 16,
                      color: AppColors.pudar,
                    ),
                    const SizedBox(width: 6),
                    // Kode booking selalu satu baris; label status yang
                    // mengalah (dipotong "…") kalau tempat sempit.
                    Text(
                      '#${p.kodeBooking}',
                      maxLines: 1,
                      style: AppTeks.inter(
                        12.5,
                        tebal: FontWeight.w600,
                        warna: AppColors.teks,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: LencanaStatusPesanan(
                          pesanan: p,
                          pembayaran: pembayaran,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Opacity(
                      opacity: redup ? 0.6 : 1,
                      child: GambarWisata(
                        url: p.fotoWisata,
                        width: 88,
                        height: 88,
                        radius: AppUkuran.sudutSedang,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.namaWisata,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTeks.jakarta(
                              16,
                              tebal: FontWeight.w800,
                              warna: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _Info(
                            Icons.calendar_month_outlined,
                            Format.tanggal(p.tanggalKunjungan),
                          ),
                          _Info(
                            Icons.confirmation_number_outlined,
                            tr(
                              '${p.jumlahTiket} tiket (${p.ringkasanTampil})',
                              '${p.jumlahTiket} tickets (${p.ringkasanTampil})',
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                _labelTotal,
                                style: AppTeks.inter(
                                  11.5,
                                  warna: AppColors.pudar,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Angka panjang mengecil, tidak keluar kartu.
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    Format.rupiah(p.totalHarga),
                                    style: AppTeks.jakarta(
                                      16,
                                      tebal: FontWeight.w800,
                                      warna: redup
                                          ? AppColors.pudar
                                          : AppColors.primer,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 44,
                        child: FilledButton.icon(
                          onPressed: onAksiUtama,
                          icon: Icon(ikonAksi, size: 18),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(labelAksi),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: p.status.masihAktif
                                ? AppColors.primer
                                : AppColors.primerMuda,
                            foregroundColor: p.status.masihAktif
                                ? AppColors.putih
                                : AppColors.primer,
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: onDetail,
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            side: const BorderSide(color: AppColors.garis),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(tr('Lihat Detail', 'View Details')),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 14, color: AppColors.primer),
          const SizedBox(width: 5),
          Expanded(
            child: Text(teks, style: AppTeks.inter(12, warna: AppColors.teks)),
          ),
        ],
      ),
    );
  }
}
