import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../models/status.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/lencana.dart';
import '../../widgets/logo_aplikasi.dart';
import '../../widgets/qr_demo.dart';
import '../../widgets/tombol_utama.dart';
import '../booking/widgets/langkah_proses.dart';
import '../utama/utama_screen.dart';
import '../../utils/bahasa.dart';

/// Halaman E-Tiket (design/E-Tiket & Pembayaran Sukses.png).
/// Dibuka dengan argumen id pemesanan (int).
///
/// E-tiket HANYA tampil kalau pembayaran sudah berhasil. Kalau belum,
/// halaman ini menampilkan pesan bahwa tiket belum terbit.
/// QR Code di sini adalah QR DEMO, bukan tiket resmi untuk dipindai petugas.
class ETiketScreen extends StatelessWidget {
  const ETiketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = PemesananRepository.instance;
    final a = ModalRoute.of(context)?.settings.arguments;
    final id = a is int ? a : -1;
    final pesanan = repo.ambilPemesanan(id);
    final tiket = repo.ambilETiket(id);
    final bayar = repo.pembayaranTerakhir(id);

    if (pesanan == null ||
        tiket == null ||
        bayar == null ||
        !bayar.sudahLunas) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('E-Tiket', 'E-Ticket'))),
        body: KeadaanKosong(
          ikon: Icons.confirmation_number_outlined,
          judul: tr('E-tiket belum terbit', 'E-ticket not issued yet'),
          pesan: tr(
            'E-tiket diterbitkan setelah pembayaran berhasil.',
            'The e-ticket is issued after a successful payment.',
          ),
          labelTombol: tr('Kembali', 'Back'),
          onTombol: () => Navigator.pop(context),
        ),
      );
    }

    // Pesanan dibatalkan: e-tiket hangus, QR tidak ditampilkan lagi.
    if (pesanan.status == StatusPemesanan.dibatalkan) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('E-Tiket', 'E-Ticket'))),
        body: KeadaanKosong(
          ikon: Icons.block_outlined,
          judul: tr('E-tiket tidak berlaku', 'E-ticket not valid'),
          pesan: tr(
            'Pesanan ${pesanan.kodeBooking} sudah dibatalkan, sehingga e-tiket ini hangus dan tidak bisa dipakai.',
            'Booking ${pesanan.kodeBooking} was cancelled, so this e-ticket is void and cannot be used.',
          ),
          labelTombol: tr('Kembali', 'Back'),
          onTombol: () => Navigator.pop(context),
        ),
      );
    }

    final teksBagikan = tr(
      'E-Tiket Explore Indonesia (DEMO)\nKode booking: ${pesanan.kodeBooking}\nDestinasi: ${pesanan.namaWisata}\nTanggal: ${Format.tanggal(pesanan.tanggalKunjungan)}\nTiket: ${pesanan.ringkasanTiket}\nPemesan: ${pesanan.namaPemesan}',
      'Explore Indonesia E-Ticket (DEMO)\nBooking code: ${pesanan.kodeBooking}\nDestination: ${pesanan.namaWisata}\nDate: ${Format.tanggal(pesanan.tanggalKunjungan)}\nTickets: ${pesanan.ringkasanTampil}\nBooked by: ${pesanan.namaPemesan}',
    );

    return Scaffold(
      appBar: AppBar(title: Text(tr('E-Tiket', 'E-Ticket'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          28,
        ),
        children: [
          const LangkahProses(aktif: 2),
          const SizedBox(height: 16),
          KartuPutih(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---- Kepala tiket: logo + kode ----
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.primerMuda,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppUkuran.sudutBesar),
                    ),
                  ),
                  child: Row(
                    children: [
                      const LogoMini(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Explore Indonesia',
                              style: AppTeks.jakarta(
                                14,
                                tebal: FontWeight.w800,
                                warna: AppColors.navy,
                              ),
                            ),
                            // Kode booking tidak boleh patah ke baris baru;
                            // kalau sempit, ukurannya mengecil sedikit.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                pesanan.kodeBooking,
                                maxLines: 1,
                                style: AppTeks.jakarta(
                                  18,
                                  tebal: FontWeight.w800,
                                  warna: AppColors.primer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Lencana.sukses(
                            teks: tr('Lunas', 'Paid'),
                            ikon: Icons.check,
                          ),
                          const SizedBox(height: 4),
                          Lencana(teks: tiket.status.labelTampil),
                        ],
                      ),
                    ],
                  ),
                ),

                // ---- Isi tiket ----
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GambarWisata(
                            url: pesanan.fotoWisata,
                            width: 64,
                            height: 64,
                            radius: AppUkuran.sudutSedang,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              pesanan.namaWisata,
                              style: AppTeks.jakarta(
                                17,
                                tebal: FontWeight.w800,
                                warna: AppColors.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      BarisRincian(
                        label: tr('Tanggal kunjungan', 'Visit date'),
                        nilai: Format.tanggal(pesanan.tanggalKunjungan),
                      ),
                      BarisRincian(
                        label: tr('Nama pemesan', 'Booked by'),
                        nilai: pesanan.namaPemesan,
                      ),
                      BarisRincian(
                        label: tr('Jumlah tiket', 'Tickets'),
                        nilai:
                            '${pesanan.jumlahTiket} (${pesanan.ringkasanTampil})',
                      ),
                      BarisRincian(
                        label: tr('Status pembayaran', 'Payment status'),
                        nilai: tr('Lunas', 'Paid'),
                        warnaNilai: AppColors.sukses,
                      ),
                      BarisRincian(
                        label: tr('Status tiket', 'Ticket status'),
                        nilai: tiket.status.labelTampil,
                      ),
                    ],
                  ),
                ),
                const _GarisSobek(),

                // ---- QR DEMO ----
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: QrDemo(
                      isi: tiket.kodeQr,
                      keterangan: tr(
                        'QR DEMO untuk identifikasi tiket di aplikasi.\nBukan tiket resmi dan tidak berlaku untuk pemindaian petugas.',
                        'DEMO QR to identify the ticket in the app.\nNot an official ticket and not valid for staff scanning.',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TombolUtama(
            label: tr('Salin Kode Booking', 'Copy Booking Code'),
            ikon: Icons.copy_rounded,
            onPressed: () => salinTeks(
              context,
              pesanan.kodeBooking,
              pesan: tr('Kode booking disalin', 'Booking code copied'),
            ),
          ),
          const SizedBox(height: 10),
          TombolUtama(
            label: tr('Bagikan (Salin Info Tiket)', 'Share (Copy Ticket Info)'),
            ikon: Icons.share_outlined,
            gaya: GayaTombol.sekunder,
            onPressed: () => salinTeks(
              context,
              teksBagikan,
              pesan: tr(
                'Info tiket disalin. Tempel di aplikasi chat.',
                'Ticket info copied. Paste it into a chat app.',
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                UtamaScreen.kembaliKeTab(context, UtamaScreen.tabBeranda),
            child: Text(tr('Kembali ke Beranda', 'Back to Home')),
          ),
        ],
      ),
    );
  }
}

/// Garis putus-putus dengan "lubang" di kiri-kanan, seperti tiket sobek.
class _GarisSobek extends StatelessWidget {
  const _GarisSobek();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const _Lubang(kiri: true),
        Expanded(
          child: LayoutBuilder(
            builder: (_, c) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                (c.maxWidth / 10).floor(),
                (_) => Container(width: 5, height: 1.5, color: AppColors.garis),
              ),
            ),
          ),
        ),
        const _Lubang(kiri: false),
      ],
    );
  }
}

class _Lubang extends StatelessWidget {
  const _Lubang({required this.kiri});
  final bool kiri;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 24,
      decoration: BoxDecoration(
        color: AppColors.latar,
        borderRadius: BorderRadius.horizontal(
          left: kiri ? Radius.zero : const Radius.circular(12),
          right: kiri ? const Radius.circular(12) : Radius.zero,
        ),
      ),
    );
  }
}
