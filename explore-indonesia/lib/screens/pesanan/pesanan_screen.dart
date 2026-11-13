import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../models/pemesanan.dart';
import '../../models/status.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/chip_pilihan.dart';
import '../../widgets/keadaan_kosong.dart';
import 'aksi_pesanan.dart';
import 'widgets/kartu_pesanan.dart';

/// Tab Pesanan Saya / My Bookings (design/My Bookings.png).
///
/// Dua tab:
/// - Aktif   : menunggu pembayaran + sudah lunas & belum dikunjungi.
/// - Riwayat : selesai, dibatalkan, gagal (bisa disaring per status).
///
/// Semua data dari PemesananRepository. Halaman ini "mendengarkan"
/// repository, jadi pesanan baru / perubahan status langsung tampil.
class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key, required this.onBukaJelajah});

  final VoidCallback onBukaJelajah;

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen>
    with SingleTickerProviderStateMixin {
  final _repo = PemesananRepository.instance;
  late final _tab = TabController(length: 2, vsync: this);

  /// Saringan tab Riwayat. null = semua.
  StatusPemesanan? _saringRiwayat;

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final aktif = _repo.pesananAktif();
        final riwayat = _repo.pesananRiwayat();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppUkuran.tepiHalaman,
                4,
                AppUkuran.tepiHalaman,
                8,
              ),
              child: _TabPil(
                pengendali: _tab,
                label: [
                  '${tr('Aktif', 'Active')} (${aktif.length})',
                  '${tr('Riwayat', 'History')} (${riwayat.length})',
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [_daftarAktif(aktif), _daftarRiwayat(riwayat)],
              ),
            ),
          ],
        );
      },
    );
  }

  // ------------------------------------------------------------ Aktif
  Widget _daftarAktif(List<Pemesanan> daftar) {
    if (daftar.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.confirmation_number_outlined,
        judul: tr('Belum ada pesanan aktif', 'No active bookings yet'),
        pesan: tr(
          'Pesan tiket wisata pertamamu. Pesanan yang menunggu pembayaran dan e-tiket yang siap dipakai akan muncul di sini.',
          'Book your first attraction ticket. Bookings awaiting payment and e-tickets ready to use will appear here.',
        ),
        labelTombol: tr('Cari Destinasi', 'Find Destinations'),
        onTombol: widget.onBukaJelajah,
      );
    }
    final terdekat = _repo.perjalananTerdekat();
    return ListView(
      key: const PageStorageKey('pesanan_aktif'),
      padding: const EdgeInsets.fromLTRB(
        AppUkuran.tepiHalaman,
        4,
        AppUkuran.tepiHalaman,
        24,
      ),
      children: [
        if (terdekat != null) ...[
          _BannerTerdekat(
            pesanan: terdekat,
            onBuka: () => bukaETiket(context, terdekat),
          ),
          const SizedBox(height: 16),
        ],
        ..._kartu(daftar),
        const _KotakBantuan(),
      ],
    );
  }

  // ------------------------------------------------------------ Riwayat
  Widget _daftarRiwayat(List<Pemesanan> semua) {
    if (semua.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.history_rounded,
        judul: tr('Riwayat masih kosong', 'No history yet'),
        pesan: tr(
          'Pesanan yang sudah selesai, dibatalkan, atau gagal akan tersimpan di sini.',
          'Completed, cancelled, or failed bookings will be kept here.',
        ),
      );
    }
    final daftar = _saringRiwayat == null
        ? semua
        : semua.where((p) => p.status == _saringRiwayat).toList();
    const saringan = [
      StatusPemesanan.selesai,
      StatusPemesanan.dibatalkan,
      StatusPemesanan.gagal,
    ];
    return ListView(
      key: const PageStorageKey('pesanan_riwayat'),
      padding: const EdgeInsets.fromLTRB(
        AppUkuran.tepiHalaman,
        4,
        AppUkuran.tepiHalaman,
        24,
      ),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChipPilihan(
                label: tr('Semua (${semua.length})', 'All (${semua.length})'),
                dipilih: _saringRiwayat == null,
                onTap: () => setState(() => _saringRiwayat = null),
              ),
              for (final s in saringan) ...[
                const SizedBox(width: 8),
                ChipPilihan(
                  label:
                      '${s.labelTampil} (${semua.where((p) => p.status == s).length})',
                  dipilih: _saringRiwayat == s,
                  onTap: () => setState(() => _saringRiwayat = s),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (daftar.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(
              tr(
                'Tidak ada pesanan berstatus "${_saringRiwayat!.labelTampil}".',
                'No bookings with status "${_saringRiwayat!.labelTampil}".',
              ),
              textAlign: TextAlign.center,
              style: AppTeks.jakarta(14, warna: AppColors.pudar),
            ),
          )
        else
          ..._kartu(daftar),
        const _KotakBantuan(),
      ],
    );
  }

  List<Widget> _kartu(List<Pemesanan> daftar) => [
    for (final p in daftar) ...[
      KartuPesanan(
        pesanan: p,
        pembayaran: _repo.pembayaranTerakhir(p.id),
        onDetail: () => bukaDetailPesanan(context, p),
        onAksiUtama: () => aksiUtamaPesanan(context, p),
      ),
      const SizedBox(height: 14),
    ],
  ];
}

/// Dua tab berbentuk pil (design/My Booking Detail.png: Aktif | Riwayat).
class _TabPil extends StatelessWidget {
  const _TabPil({required this.pengendali, required this.label});
  final TabController pengendali;
  final List<String> label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(999),
      ),
      child: TabBar(
        controller: pengendali,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: AppColors.primer,
          borderRadius: BorderRadius.circular(999),
        ),
        labelColor: AppColors.putih,
        unselectedLabelColor: AppColors.navy,
        labelStyle: AppTeks.jakarta(14, tebal: FontWeight.w700),
        unselectedLabelStyle: AppTeks.jakarta(14, tebal: FontWeight.w600),
        tabs: [for (final l in label) Tab(text: l)],
      ),
    );
  }
}

/// Banner biru "Perjalanan Terdekat" (bagian atas design/My Bookings.png).
class _BannerTerdekat extends StatelessWidget {
  const _BannerTerdekat({required this.pesanan, required this.onBuka});
  final Pemesanan pesanan;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primer, AppColors.primerTua],
        ),
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.putih.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              color: AppColors.putih,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('PERJALANAN TERDEKAT', 'NEXT TRIP'),
                  style: AppTeks.inter(
                    10.5,
                    tebal: FontWeight.w700,
                    warna: AppColors.putih.withValues(alpha: 0.85),
                  ),
                ),
                Text(
                  tr(
                    '${pesanan.namaWisata} (${pesanan.jumlahTiket} Tiket)',
                    '${pesanan.namaWisata} (${pesanan.jumlahTiket} Tickets)',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(
                    16,
                    tebal: FontWeight.w800,
                    warna: AppColors.putih,
                  ),
                ),
                Text(
                  Format.tanggal(pesanan.tanggalKunjungan),
                  style: AppTeks.inter(12, warna: AppColors.putih),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: onBuka,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.putih,
              foregroundColor: AppColors.primer,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            icon: const Icon(Icons.qr_code_2_rounded, size: 18),
            label: Text(tr('E-Tiket', 'E-Ticket')),
          ),
        ],
      ),
    );
  }
}

/// Kotak "Butuh Bantuan Tiket?" -> Pusat Bantuan.
class _KotakBantuan extends StatelessWidget {
  const _KotakBantuan();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.putih,
            child: Icon(Icons.support_agent_rounded, color: AppColors.primer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Butuh Bantuan Tiket?', 'Need Help With a Ticket?'),
                  style: AppTeks.jakarta(
                    14,
                    tebal: FontWeight.w700,
                    warna: AppColors.navy,
                  ),
                ),
                Text(
                  tr(
                    'Panduan pembayaran, e-tiket & pembatalan',
                    'Payment, e-ticket & cancellation guides',
                  ),
                  style: AppTeks.inter(12, warna: AppColors.teks),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, Rute.bantuan),
            style: TextButton.styleFrom(
              backgroundColor: AppColors.putih,
              shape: const StadiumBorder(),
            ),
            child: Text(tr('Bantuan', 'Help')),
          ),
        ],
      ),
    );
  }
}
