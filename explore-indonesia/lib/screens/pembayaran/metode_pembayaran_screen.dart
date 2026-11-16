import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/pemesanan_repository.dart';
import '../../models/metode_pembayaran.dart';
import '../../models/pemesanan.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../widgets/bilah_bawah.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/label_simulasi.dart';
import '../../widgets/logo_metode.dart';
import '../../widgets/pesan_singkat.dart';
import '../booking/widgets/langkah_proses.dart';
import '../../utils/bahasa.dart';
import '../../widgets/catatan_bahasa_asli.dart';

/// Halaman Pilih Metode Pembayaran (design/Pilih Metode Pembayaran.png).
///
/// Dibuka dengan argumen id pemesanan (int). Metode dikelompokkan:
/// QRIS, Virtual Account, Dompet Digital, Bayar di Lokasi.
/// Hanya satu metode yang bisa dipilih (radio). "Konfirmasi Pembayaran"
/// membuat tagihan SIMULASI lalu membuka halaman Status Pembayaran.
class MetodePembayaranScreen extends StatefulWidget {
  const MetodePembayaranScreen({super.key});

  @override
  State<MetodePembayaranScreen> createState() => _MetodePembayaranScreenState();
}

class _MetodePembayaranScreenState extends State<MetodePembayaranScreen> {
  final _repo = PemesananRepository.instance;
  late Future<List<MetodePembayaran>> _daftar = _repo.ambilMetodePembayaran();

  /// Tombol "Coba Lagi" saat daftar metode gagal diambil dari server.
  void _cobaLagi() =>
      setState(() => _daftar = _repo.ambilMetodePembayaran());
  String? _dipilih;
  bool _memuat = false;

  int? get _idPesanan {
    final a = ModalRoute.of(context)?.settings.arguments;
    return a is int ? a : null;
  }

  Future<void> _konfirmasi(Pemesanan pesanan) async {
    if (_dipilih == null) {
      tampilkanPesan(
        context,
        tr(
          'Pilih salah satu metode pembayaran',
          'Please choose a payment method',
        ),
        gagal: true,
      );
      return;
    }
    setState(() => _memuat = true);
    try {
      await _repo.buatPembayaran(pesanan.id, _dipilih!);
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        Rute.statusBayar,
        arguments: pesanan.id,
      );
    } on PemesananException catch (e) {
      if (!mounted) return;
      setState(() => _memuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = _idPesanan;
    final pesanan = id == null ? null : _repo.ambilPemesanan(id);
    if (pesanan == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(tr('Pesanan tidak ditemukan.', 'Booking not found.')),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr('Pembayaran', 'Payment'))),
      bottomNavigationBar: BilahBawah(
        label: tr('Total Pembayaran', 'Total Payment'),
        nilai: Format.rupiah(pesanan.totalHarga),
        labelTombol: tr('Konfirmasi Pembayaran', 'Confirm Payment'),
        ikonTombol: null,
        sedangMemuat: _memuat,
        onTombol: () => _konfirmasi(pesanan),
      ),
      body: FutureBuilder<List<MetodePembayaran>>(
        future: _daftar,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final e = snapshot.error;
            return KeadaanKosong(
              ikon: Icons.wifi_off_rounded,
              judul: tr('Gagal memuat data', 'Failed to load data'),
              pesan: e is ApiException
                  ? e.pesan
                  : tr('Terjadi kesalahan.', 'Something went wrong.'),
              labelTombol: tr('Coba Lagi', 'Try Again'),
              onTombol: _cobaLagi,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final semua = snapshot.data!;
          if (semua.isEmpty) {
            // Semua saklar "Tampil di Aplikasi" di admin sedang mati.
            return KeadaanKosong(
              ikon: Icons.payments_outlined,
              judul: tr(
                'Belum ada metode pembayaran',
                'No payment methods available',
              ),
              pesan: tr(
                'Metode pembayaran sedang tidak tersedia. Coba lagi nanti.',
                'Payment methods are currently unavailable. Please try again later.',
              ),
              labelTombol: tr('Coba Lagi', 'Try Again'),
              onTombol: _cobaLagi,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppUkuran.tepiHalaman,
              4,
              AppUkuran.tepiHalaman,
              24,
            ),
            children: [
              const LangkahProses(aktif: 1),
              const SizedBox(height: 12),
              const LabelSimulasi(),
              const SizedBox(height: 12),
              CatatanBahasaAsli(
                tampil: tanpaTerjemahan([
                  for (final m in semua) m.keteranganEn,
                ]),
              ),
              _RingkasanTagihan(pesanan: pesanan),
              const SizedBox(height: 16),
              RadioGroup<String>(
                groupValue: _dipilih,
                onChanged: (k) {
                  if (!_memuat) setState(() => _dipilih = k);
                },
                child: Column(
                  children: [
                    for (final kelompok in KelompokMetode.values)
                      if (semua.any((m) => m.kelompok == kelompok)) ...[
                        KartuPutih(
                          judul: kelompok.labelTampil,
                          ikonJudul: _ikonKelompok(kelompok),
                          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                          child: Column(
                            children: [
                              for (final m in semua.where(
                                (m) => m.kelompok == kelompok,
                              ))
                                _PilihanMetode(
                                  metode: m,
                                  dipilih: _dipilih == m.kode,
                                  onTap: () =>
                                      setState(() => _dipilih = m.kode),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static IconData _ikonKelompok(KelompokMetode k) => switch (k) {
    KelompokMetode.virtualAccount => Icons.account_balance_outlined,
    KelompokMetode.instan => Icons.qr_code_2_rounded,
    KelompokMetode.eWallet => Icons.account_balance_wallet_outlined,
    KelompokMetode.diLokasi => Icons.storefront_outlined,
  };
}

class _RingkasanTagihan extends StatelessWidget {
  const _RingkasanTagihan({required this.pesanan});
  final Pemesanan pesanan;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('TOTAL TAGIHAN', 'AMOUNT DUE'),
            style: AppTeks.inter(
              11.5,
              tebal: FontWeight.w700,
              warna: AppColors.teks,
            ),
          ),
          Text(
            Format.rupiah(pesanan.totalHarga),
            style: AppTeks.jakarta(
              26,
              tebal: FontWeight.w800,
              warna: AppColors.primer,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              '${pesanan.namaWisata} • ${Format.tanggalPendek(pesanan.tanggalKunjungan)}\n${pesanan.ringkasanTiket} • Kode ${pesanan.kodeBooking}',
              '${pesanan.namaWisata} • ${Format.tanggalPendek(pesanan.tanggalKunjungan)}\n${pesanan.ringkasanTampil} • Code ${pesanan.kodeBooking}',
            ),
            style: AppTeks.jakarta(12.5, warna: AppColors.teks),
          ),
        ],
      ),
    );
  }
}

class _PilihanMetode extends StatelessWidget {
  const _PilihanMetode({
    required this.metode,
    required this.dipilih,
    required this.onTap,
  });

  final MetodePembayaran metode;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dipilih ? AppColors.primerMuda : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
          child: Row(
            children: [
              LogoMetode(metode: metode, ukuran: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teksData(metode.nama, metode.namaEn),
                      style: AppTeks.jakarta(
                        14,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    Text(
                      teksData(metode.keterangan, metode.keteranganEn),
                      style: AppTeks.inter(11.5, warna: AppColors.teks),
                    ),
                  ],
                ),
              ),
              Radio<String>(value: metode.kode),
            ],
          ),
        ),
      ),
    );
  }
}
