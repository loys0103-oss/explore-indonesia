import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/metode_pembayaran.dart';
import '../../../models/pembayaran.dart';
import '../../../models/pemesanan.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/format.dart';
import '../../../utils/salin.dart';
import '../../../widgets/kartu_putih.dart';
import '../../../widgets/label_simulasi.dart';
import '../../../widgets/lencana.dart';
import '../../../widgets/logo_metode.dart';
import '../../../widgets/qr_demo.dart';
import '../../../widgets/tombol_utama.dart';
import '../../../utils/bahasa.dart';

/// Tampilan "Menunggu Pembayaran" (design/Instruksi Pembayaran BCA VA.png).
///
/// Isinya berbeda sesuai metode:
/// - Virtual Account: nomor VA simulasi + langkah transfer
/// - QRIS: QR DEMO (bukan QRIS sungguhan)
/// - E-Wallet: langkah konfirmasi di aplikasi
/// - Bayar di Lokasi: kode booking untuk ditunjukkan di loket
class TampilanMenunggu extends StatelessWidget {
  const TampilanMenunggu({
    super.key,
    required this.pesanan,
    required this.pembayaran,
    required this.metode,
    required this.sedangMemuat,
    required this.onCekStatus,
    required this.onKonfirmasiPetugas,
    required this.onGantiMetode,
    required this.onBayarNanti,
    required this.onWaktuHabis,
  });

  final Pemesanan pesanan;
  final Pembayaran pembayaran;
  final MetodePembayaran metode;
  final bool sedangMemuat;
  final VoidCallback onCekStatus;
  final VoidCallback onKonfirmasiPetugas;
  final VoidCallback onGantiMetode;
  final VoidCallback onBayarNanti;
  final VoidCallback onWaktuHabis;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LabelSimulasi(),
        const SizedBox(height: 12),
        _KartuBatasWaktu(
          pembayaran: pembayaran,
          diLokasi: metode.diLokasi,
          onWaktuHabis: onWaktuHabis,
        ),
        const SizedBox(height: 14),
        KartuPutih(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LogoMetode(metode: metode, ukuran: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      teksData(metode.nama, metode.namaEn),
                      style: AppTeks.jakarta(
                        15.5,
                        tebal: FontWeight.w800,
                        warna: AppColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ..._isiMetode(context),
              const SizedBox(height: 12),
              _KotakSalin(
                label: tr('Total Tagihan', 'Amount Due'),
                nilai: Format.rupiah(pembayaran.jumlah),
                teksSalin: '${pembayaran.jumlah}',
                pesan: tr('Jumlah tagihan disalin', 'Amount copied'),
                besar: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _RingkasanPesanan(pesanan: pesanan),
        const SizedBox(height: 20),

        // ---- Tombol ----
        if (metode.diLokasi) ...[
          TombolUtama(
            label: tr(
              'Simulasi: Konfirmasi Petugas Loket',
              'Simulate: Counter Staff Confirmation',
            ),
            ikon: Icons.verified_outlined,
            gaya: GayaTombol.utama,
            sedangMemuat: sedangMemuat,
            onPressed: onKonfirmasiPetugas,
          ),
          const SizedBox(height: 10),
        ],
        TombolUtama(
          label: tr('Cek Status Pembayaran', 'Check Payment Status'),
          ikon: Icons.sync_rounded,
          gaya: metode.diLokasi ? GayaTombol.sekunder : GayaTombol.utama,
          sedangMemuat: sedangMemuat && !metode.diLokasi,
          onPressed: sedangMemuat ? null : onCekStatus,
        ),
        const SizedBox(height: 10),
        TombolUtama(
          label: tr('Ganti Metode Pembayaran', 'Change Payment Method'),
          ikon: Icons.swap_horiz_rounded,
          gaya: GayaTombol.garis,
          onPressed: sedangMemuat ? null : onGantiMetode,
        ),
        TextButton.icon(
          onPressed: sedangMemuat ? null : onBayarNanti,
          icon: const Icon(Icons.bookmark_border_rounded),
          label: Text(
            tr(
              'Bayar Nanti & Simpan ke Pesanan Saya',
              'Pay Later & Save to My Bookings',
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _isiMetode(BuildContext context) {
    switch (metode.kelompok) {
      case KelompokMetode.virtualAccount:
        final va = pembayaran.nomorVa ?? '-';
        return [
          _KotakSalin(
            label: tr(
              'Nomor Virtual Account (SIMULASI)',
              'Virtual Account Number (SIMULATION)',
            ),
            nilai: _kelompokkan(va),
            teksSalin: va,
            pesan: tr('Nomor VA disalin', 'VA number copied'),
          ),
          const SizedBox(height: 12),
          Text(
            tr('Panduan Pembayaran', 'Payment Guide'),
            style: AppTeks.subjudul,
          ),
          const SizedBox(height: 6),
          ..._langkah([
            tr(
              'Buka aplikasi mobile banking atau ATM ${metode.singkatan}.',
              'Open the ${metode.singkatan} mobile banking app or ATM.',
            ),
            tr(
              'Pilih menu Transfer > Virtual Account.',
              'Choose Transfer > Virtual Account.',
            ),
            tr(
              'Masukkan nomor VA di atas, periksa nama penerima "Explore Indonesia".',
              'Enter the VA number above and check the recipient name "Explore Indonesia".',
            ),
            tr(
              'Pastikan jumlah sama persis, lalu konfirmasi dengan PIN.',
              'Make sure the amount matches exactly, then confirm with your PIN.',
            ),
          ]),
        ];
      case KelompokMetode.instan:
        return [
          Center(
            child: QrDemo(
              isi:
                  'DEMO-BUKAN-QRIS|Explore Indonesia|${pesanan.kodeBooking}|'
                  '${pembayaran.jumlah}',
              keterangan: tr(
                'QR DEMO – bukan QRIS asli, tidak dapat dipakai membayar',
                'DEMO QR – not a real QRIS, cannot be used to pay',
              ),
            ),
          ),
          const SizedBox(height: 12),
          ..._langkah([
            tr(
              'Saat sudah terhubung payment gateway, QRIS asli tampil di sini.',
              'Once a payment gateway is connected, a real QRIS will appear here.',
            ),
            tr(
              'Pindai dengan aplikasi bank atau e-wallet yang mendukung QRIS.',
              'Scan with a bank or e-wallet app that supports QRIS.',
            ),
            tr(
              'Periksa nominal, lalu konfirmasi pembayaran.',
              'Check the amount, then confirm the payment.',
            ),
          ]),
        ];
      case KelompokMetode.eWallet:
        return [
          ..._langkah([
            tr(
              'Buka aplikasi ${metode.nama} di HP kamu.',
              'Open the ${metode.nama} app on your phone.',
            ),
            tr(
              'Cari notifikasi tagihan dari "Explore Indonesia".',
              'Look for the payment request from "Explore Indonesia".',
            ),
            tr(
              'Periksa nominal, lalu konfirmasi dengan PIN.',
              'Check the amount, then confirm with your PIN.',
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            tr(
              'Mode simulasi: tidak ada notifikasi yang benar-benar dikirim ke aplikasi ${metode.nama}.',
              'Simulation mode: no notification is actually sent to the ${metode.nama} app.',
            ),
            style: AppTeks.inter(11.5, warna: AppColors.aksenTua),
          ),
        ];
      case KelompokMetode.diLokasi:
        return [
          _KotakSalin(
            label: tr(
              'Kode Booking (tunjukkan di loket)',
              'Booking Code (show at the counter)',
            ),
            nilai: pesanan.kodeBooking,
            teksSalin: pesanan.kodeBooking,
            pesan: tr('Kode booking disalin', 'Booking code copied'),
          ),
          const SizedBox(height: 12),
          ..._langkah([
            tr(
              'Datang ke loket ${pesanan.namaWisata} pada tanggal kunjungan.',
              'Go to the ${pesanan.namaWisata} ticket counter on your visit date.',
            ),
            tr(
              'Tunjukkan kode booking dan bayar tunai/non-tunai ke petugas.',
              'Show the booking code and pay the staff (cash or cashless).',
            ),
            tr(
              'Petugas mengonfirmasi pembayaran, lalu e-tiket diterbitkan.',
              'The staff confirm the payment, then the e-ticket is issued.',
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            tr(
              'Status pesanan tetap "Menunggu Pembayaran" sampai petugas mengonfirmasi. Tiket belum lunas.',
              'The booking stays "Awaiting Payment" until the staff confirm it. The ticket is not paid yet.',
            ),
            style: AppTeks.inter(12, warna: AppColors.aksenTua),
          ),
        ];
    }
  }

  static String _kelompokkan(String angka) =>
      angka.replaceAllMapped(RegExp(r'.{4}'), (m) => '${m.group(0)} ').trim();

  static List<Widget> _langkah(List<String> isi) => [
    for (var i = 0; i < isi.length; i++)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: AppColors.primerMuda,
              child: Text(
                '${i + 1}',
                style: AppTeks.jakarta(
                  11.5,
                  tebal: FontWeight.w800,
                  warna: AppColors.primer,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isi[i],
                style: AppTeks.jakarta(13, tinggiBaris: 1.45),
              ),
            ),
          ],
        ),
      ),
  ];
}

/// Kartu status + batas waktu + hitung mundur yang berjalan setiap detik.
class _KartuBatasWaktu extends StatefulWidget {
  const _KartuBatasWaktu({
    required this.pembayaran,
    required this.diLokasi,
    required this.onWaktuHabis,
  });

  final Pembayaran pembayaran;
  final bool diLokasi;
  final VoidCallback onWaktuHabis;

  @override
  State<_KartuBatasWaktu> createState() => _KartuBatasWaktuState();
}

class _KartuBatasWaktuState extends State<_KartuBatasWaktu> {
  Timer? _detik;

  @override
  void initState() {
    super.initState();
    _detik = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (DateTime.now().isAfter(widget.pembayaran.batasWaktu)) {
        _detik?.cancel();
        widget.onWaktuHabis();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _detik?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sisa = widget.pembayaran.batasWaktu.difference(DateTime.now());
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Lencana.peringatan(
            teks: tr('Menunggu Pembayaran', 'Awaiting Payment'),
            ikon: Icons.circle,
          ),
          const SizedBox(height: 8),
          Text(
            widget.diLokasi
                ? tr('Bayar di loket paling lambat:', 'Pay at the counter by:')
                : tr(
                    'Selesaikan pembayaran sebelum:',
                    'Complete payment before:',
                  ),
            style: AppTeks.jakarta(13, warna: AppColors.teks),
          ),
          Text(
            Format.tanggalJam(widget.pembayaran.batasWaktu),
            style: AppTeks.jakarta(
              17,
              tebal: FontWeight.w800,
              warna: AppColors.navy,
            ),
          ),
          if (!widget.diLokasi) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.hourglass_bottom_rounded,
                  size: 18,
                  color: AppColors.primer,
                ),
                const SizedBox(width: 6),
                // Flexible: tulisan "Sisa waktu" boleh menyusut di layar
                // sempit, sedangkan angka hitung mundur selalu utuh.
                Flexible(
                  child: Text(
                    tr('Sisa waktu: ', 'Time left: '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTeks.jakarta(13),
                  ),
                ),
                Text(
                  Format.hitungMundur(sisa),
                  style:
                      AppTeks.jakarta(
                        18,
                        tebal: FontWeight.w800,
                        warna: AppColors.bahaya,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Kotak abu berisi label, nilai besar, dan tombol "Salin".
class _KotakSalin extends StatelessWidget {
  const _KotakSalin({
    required this.label,
    required this.nilai,
    required this.teksSalin,
    required this.pesan,
    this.besar = false,
  });

  final String label;
  final String nilai;
  final String teksSalin;
  final String pesan;
  final bool besar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.latarLembut,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTeks.inter(11.5, warna: AppColors.teks)),
                const SizedBox(height: 2),
                Text(
                  nilai,
                  style: AppTeks.jakarta(
                    besar ? 22 : 18,
                    tebal: FontWeight.w800,
                    warna: besar ? AppColors.primer : AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () => salinTeks(context, teksSalin, pesan: pesan),
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(tr('Salin', 'Copy')),
          ),
        ],
      ),
    );
  }
}

class _RingkasanPesanan extends StatelessWidget {
  const _RingkasanPesanan({required this.pesanan});
  final Pemesanan pesanan;

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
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
            label: tr('Tiket', 'Tickets'),
            nilai: pesanan.ringkasanTampil,
          ),
        ],
      ),
    );
  }
}
