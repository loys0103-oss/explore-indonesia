import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../data/wisata_repository.dart';
import '../../models/pemesanan.dart';
import '../../models/status.dart';
import '../../models/wisata.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import 'aksi_pesanan.dart';
import 'widgets/lembar_pembatalan.dart';
import 'widgets/lencana_status_pesanan.dart';
import '../../utils/bahasa.dart';

/// Halaman Detail Pesanan (design/Detail Booking.png & My Booking Detail.png).
///
/// Dibuka dengan argumen ID pemesanan (int). Semua data diambil dari
/// PemesananRepository berdasarkan ID itu, bukan data tetap.
class DetailPesananScreen extends StatefulWidget {
  const DetailPesananScreen({super.key});

  @override
  State<DetailPesananScreen> createState() => _DetailPesananScreenState();
}

class _DetailPesananScreenState extends State<DetailPesananScreen> {
  final _repo = PemesananRepository.instance;
  Future<Wisata?>? _wisata;
  bool _memuat = false;

  int? get _id {
    final a = ModalRoute.of(context)?.settings.arguments;
    return a is int ? a : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Lokasi wisata diambil dari WisataRepository (sekali saja).
    if (_wisata == null) {
      final p = _id == null ? null : _repo.ambilPemesanan(_id!);
      if (p != null) _wisata = WisataRepository().ambilDetail(p.wisataId);
    }
  }

  Future<void> _batalkan(Pemesanan p) async {
    final alasan = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.putih,
      builder: (_) => const LembarAlasanBatal(),
    );
    if (alasan == null || !mounted) return;
    final yakin = await konfirmasiPembatalan(context, p, alasan);
    if (!yakin || !mounted) return;
    setState(() => _memuat = true);
    try {
      await _repo.batalkan(p.id, alasan: alasan);
      if (mounted) {
        tampilkanPesan(
          context,
          tr(
            'Pesanan ${p.kodeBooking} dibatalkan',
            'Booking ${p.kodeBooking} cancelled',
          ),
        );
      }
    } on PemesananException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  String _teksBagikan(Pemesanan p, String metode) => [
    tr('Pesanan Explore Indonesia', 'Explore Indonesia Booking'),
    '${tr('Kode booking', 'Booking code')}: ${p.kodeBooking}',
    '${tr('Destinasi', 'Destination')}: ${p.namaWisata}',
    '${tr('Tanggal kunjungan', 'Visit date')}: '
        '${Format.tanggal(p.tanggalKunjungan)}',
    '${tr('Tiket', 'Tickets')}: ${p.ringkasanTampil}',
    'Total: ${Format.rupiah(p.totalHarga)}',
    '${tr('Metode bayar', 'Payment method')}: $metode',
    'Status: ${p.status.labelTampil}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final p = _id == null ? null : _repo.ambilPemesanan(_id!);
        if (p == null) {
          return Scaffold(
            appBar: AppBar(
              title: Text(tr('Detail Pesanan', 'Booking Details')),
            ),
            body: KeadaanKosong(
              ikon: Icons.search_off_rounded,
              judul: tr('Pesanan tidak ditemukan', 'Booking not found'),
              pesan: tr(
                'Pesanan ini tidak ada atau bukan milik akunmu.',
                'This booking does not exist or does not belong to your account.',
              ),
              labelTombol: tr('Kembali', 'Back'),
              onTombol: () => Navigator.pop(context),
            ),
          );
        }
        return _isi(p);
      },
    );
  }

  Widget _isi(Pemesanan p) {
    final bayar = _repo.pembayaranTerakhir(p.id);
    final metode = bayar == null ? null : _repo.metodeDariKode(bayar.metode);
    final namaMetode =
        (metode == null ? null : teksData(metode.nama, metode.namaEn)) ??
        tr('Belum dipilih', 'Not selected');
    final alasanTolak = _repo.alasanTidakBisaBatal(p);
    final lunas = bayar?.sudahLunas ?? false;
    final refund = _repo.ambilRefund(p.id);

    return Scaffold(
      appBar: AppBar(title: Text(tr('Detail Pesanan', 'Booking Details'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          28,
        ),
        children: [
          // ---- Foto + nama + lokasi ----
          KartuPutih(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hanya sudut ATAS yang bulat (mengikuti kartu); bagian
                // bawah foto lurus menyambung ke isi kartu.
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppUkuran.sudutBesar),
                  ),
                  child: GambarWisata(
                    url: p.fotoWisata,
                    width: double.infinity,
                    height: 150,
                    radius: 0,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LencanaStatusPesanan(pesanan: p, pembayaran: bayar),
                      const SizedBox(height: 8),
                      Text(
                        p.namaWisata,
                        style: AppTeks.jakarta(
                          20,
                          tebal: FontWeight.w800,
                          warna: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FutureBuilder<Wisata?>(
                        future: _wisata,
                        builder: (context, s) => Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: AppColors.primer,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                s.data?.alamat ??
                                    (s.connectionState == ConnectionState.done
                                        ? '-'
                                        : tr(
                                            'Memuat lokasi…',
                                            'Loading location…',
                                          )),
                                style: AppTeks.jakarta(
                                  13,
                                  warna: AppColors.teks,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Informasi pemesanan ----
          KartuPutih(
            judul: tr('Detail Pemesanan', 'Booking Information'),
            ikonJudul: Icons.receipt_long_outlined,
            child: Column(
              children: [
                BarisRincian(
                  label: tr('Kode booking', 'Booking code'),
                  nilai: p.kodeBooking,
                  tebal: true,
                ),
                BarisRincian(
                  label: tr('Tanggal pemesanan', 'Booking date'),
                  nilai: Format.tanggalJam(p.dibuatPada),
                ),
                BarisRincian(
                  label: tr('Tanggal kunjungan', 'Visit date'),
                  nilai: Format.tanggal(p.tanggalKunjungan),
                ),
                BarisRincian(
                  label: tr('Jumlah tiket', 'Tickets'),
                  nilai: '${p.jumlahTiket} (${p.ringkasanTampil})',
                ),
                BarisRincian(
                  label: tr('Status pemesanan', 'Booking status'),
                  nilai: p.status.labelTampil,
                  warnaNilai: _warnaStatus(p.status),
                ),
                if (p.dibatalkanPada != null)
                  BarisRincian(
                    label: tr('Dibatalkan pada', 'Cancelled on'),
                    nilai: Format.tanggalJam(p.dibatalkanPada!),
                  ),
                if (p.alasanBatal != null)
                  BarisRincian(
                    label: tr('Alasan batal', 'Cancellation reason'),
                    nilai: trNama(p.alasanBatal!),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Data pemesan ----
          KartuPutih(
            judul: tr('Informasi Pemesan', 'Booker Information'),
            ikonJudul: Icons.badge_outlined,
            child: Column(
              children: [
                BarisRincian(label: tr('Nama', 'Name'), nilai: p.namaPemesan),
                BarisRincian(label: 'Email', nilai: p.emailPemesan),
                BarisRincian(
                  label: tr('Telepon', 'Phone'),
                  nilai: p.teleponPemesan,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Rincian harga & pembayaran ----
          KartuPutih(
            judul: tr('Rincian Pembayaran', 'Payment Details'),
            ikonJudul: Icons.payments_outlined,
            child: Column(
              children: [
                for (final d in p.detail)
                  BarisRincian(
                    label:
                        '${d.jumlah}x ${trNama(d.jenisTiket)} @ ${Format.rupiah(d.hargaSatuan)}',
                    nilai: Format.rupiah(d.subtotal),
                  ),
                BarisRincian(
                  label: tr('Biaya layanan', 'Service fee'),
                  nilai: p.biayaLayanan == 0
                      ? tr('Gratis', 'Free')
                      : Format.rupiah(p.biayaLayanan),
                  warnaNilai: p.biayaLayanan == 0 ? AppColors.sukses : null,
                ),
                const Divider(height: 20),
                BarisRincian(
                  label: tr('Total pembayaran', 'Total payment'),
                  nilai: Format.rupiah(p.totalHarga),
                  tebal: true,
                ),
                const Divider(height: 20),
                BarisRincian(
                  label: tr('Metode pembayaran', 'Payment method'),
                  nilai: namaMetode,
                ),
                BarisRincian(
                  label: tr('Status pembayaran', 'Payment status'),
                  nilai:
                      bayar?.status.labelTampil ??
                      tr('Belum dibayar', 'Unpaid'),
                  warnaNilai: lunas ? AppColors.sukses : AppColors.aksenTua,
                ),
                if (bayar?.dibayarPada != null)
                  BarisRincian(
                    label: tr('Waktu pelunasan', 'Paid at'),
                    nilai: Format.tanggalJam(bayar!.dibayarPada!),
                  ),
              ],
            ),
          ),

          if (refund != null) ...[
            const SizedBox(height: 16),
            KartuPutih(
              judul: tr('Pengembalian Dana', 'Refund'),
              ikonJudul: Icons.currency_exchange_rounded,
              child: Column(
                children: [
                  BarisRincian(
                    label: tr('Status refund', 'Refund status'),
                    nilai: refund.status.labelTampil,
                    warnaNilai: AppColors.aksenTua,
                  ),
                  BarisRincian(
                    label: tr('Jumlah', 'Amount'),
                    nilai: Format.rupiah(refund.jumlah),
                  ),
                  BarisRincian(
                    label: tr('Diajukan pada', 'Requested on'),
                    nilai: Format.tanggalJam(refund.diajukanPada),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Catatan(
              ikon: Icons.info_outline,
              teks: tr(
                'Pengajuan refund sudah tercatat, tetapi pengembalian dana '
                    'BELUM otomatis (sistem refund belum tersedia). Hubungi '
                    'Pusat Bantuan dengan kode booking ini.',
                'Your refund request is recorded, but refunds are NOT '
                    'automatic yet (no refund system available). Contact the '
                    'Help Center with this booking code.',
              ),
            ),
          ] else if (p.status == StatusPemesanan.dibatalkan && lunas) ...[
            const SizedBox(height: 12),
            _Catatan(
              ikon: Icons.info_outline,
              teks: tr(
                'Pengembalian dana BELUM otomatis (sistem refund belum tersedia). Hubungi Pusat Bantuan dengan kode booking ini.',
                'Refunds are NOT automatic yet (no refund system available). Contact the Help Center with this booking code.',
              ),
            ),
          ],
          const SizedBox(height: 20),

          // ---- Tombol ----
          if (p.status == StatusPemesanan.aktif) ...[
            TombolUtama(
              label: tr('Lihat E-Tiket', 'View E-Ticket'),
              ikon: Icons.qr_code_2_rounded,
              onPressed: () => bukaETiket(context, p),
            ),
            const SizedBox(height: 10),
          ],
          if (p.status == StatusPemesanan.menungguPembayaran) ...[
            TombolUtama(
              label: tr('Lanjutkan Pembayaran', 'Continue Payment'),
              ikon: Icons.account_balance_wallet_outlined,
              onPressed: () => bukaPembayaran(context, p),
            ),
            const SizedBox(height: 10),
          ],
          if (!p.status.masihAktif) ...[
            TombolUtama(
              label: tr('Pesan Lagi', 'Book Again'),
              ikon: Icons.replay_rounded,
              onPressed: () => pesanLagi(context, p),
            ),
            const SizedBox(height: 10),
          ],
          TombolUtama(
            label: tr('Bagikan Info Pesanan', 'Share Booking Info'),
            ikon: Icons.share_outlined,
            gaya: GayaTombol.sekunder,
            onPressed: () => salinTeks(
              context,
              _teksBagikan(p, namaMetode),
              pesan: tr(
                'Info pesanan disalin. Tempel di aplikasi chat.',
                'Booking info copied. Paste it into a chat app.',
              ),
            ),
          ),
          const SizedBox(height: 10),
          TombolUtama(
            label: tr('Hubungi Pusat Bantuan', 'Contact Help Center'),
            ikon: Icons.support_agent_rounded,
            gaya: GayaTombol.garis,
            onPressed: () => Navigator.pushNamed(context, Rute.bantuan),
          ),
          const SizedBox(height: 16),

          // ---- Pembatalan ----
          if (alasanTolak == null)
            OutlinedButton.icon(
              onPressed: _memuat ? null : () => _batalkan(p),
              icon: _memuat
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cancel_outlined),
              label: Text(tr('Batalkan Pesanan', 'Cancel Booking')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.bahaya,
                side: const BorderSide(color: AppColors.bahaya),
                minimumSize: const Size.fromHeight(48),
              ),
            )
          else if (p.status.masihAktif)
            _Catatan(ikon: Icons.lock_clock_outlined, teks: alasanTolak),
          const SizedBox(height: 8),
          Text(
            tr(
              'Aturan pembatalan: pesanan belum dibayar boleh dibatalkan kapan saja; pesanan lunas paling lambat H-${AturanPembatalan.batasHariSebelumKunjungan} sebelum tanggal kunjungan.',
              'Cancellation rules: unpaid bookings can be cancelled anytime; paid bookings at the latest ${AturanPembatalan.batasHariSebelumKunjungan} day(s) before the visit date.',
            ),
            textAlign: TextAlign.center,
            style: AppTeks.kecil,
          ),
        ],
      ),
    );
  }

  static Color _warnaStatus(StatusPemesanan s) => switch (s) {
    StatusPemesanan.aktif => AppColors.sukses,
    StatusPemesanan.menungguPembayaran => AppColors.aksenTua,
    StatusPemesanan.selesai => AppColors.navy,
    StatusPemesanan.dibatalkan || StatusPemesanan.gagal => AppColors.bahaya,
  };
}

class _Catatan extends StatelessWidget {
  const _Catatan({required this.ikon, required this.teks});
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.aksenMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: AppColors.aksenTua),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              teks,
              style: AppTeks.inter(12.5, warna: AppColors.aksenTua),
            ),
          ),
        ],
      ),
    );
  }
}
