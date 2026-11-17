import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../models/pesanan_server.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import 'widgets/status_server.dart';

/// Tab Pesanan Saya, mode SERVER (Langkah 7 Bagian B).
///
/// Membaca GET /api/akun/pemesanan. Dua tab:
/// - Aktif   : Menunggu Pembayaran, Menunggu Konfirmasi, Dikonfirmasi
/// - Riwayat : Selesai, Dibatalkan, Gagal
/// Tarik layar ke bawah (atau tombol segarkan) untuk mengambil status
/// terbaru, misalnya setelah admin menekan Konfirmasi.
class PesananSayaServer extends StatefulWidget {
  const PesananSayaServer({super.key, required this.onBukaJelajah});
  final VoidCallback onBukaJelajah;

  @override
  State<PesananSayaServer> createState() => _PesananSayaServerState();
}

class _PesananSayaServerState extends State<PesananSayaServer>
    with SingleTickerProviderStateMixin {
  final _repo = PesananServerRepository.instance;
  late final _tab = TabController(length: 2, vsync: this);
  String? _galat;
  bool _memuat = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      await _repo.muatSemua();
    } on PemesananException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final semua = _repo.daftar;
        if (semua == null) {
          if (_galat != null) {
            return KeadaanKosong(
              ikon: Icons.cloud_off_rounded,
              judul: tr('Pesanan gagal dimuat', 'Bookings could not be loaded'),
              pesan: _galat!,
              labelTombol: tr('Coba Lagi', 'Try Again'),
              onTombol: _muat,
            );
          }
          return const Center(child: CircularProgressIndicator());
        }
        final aktif = [
          for (final p in semua)
            if (PesananServerRepository.statusAktif.contains(p.status)) p,
        ];
        final riwayat = [
          for (final p in semua)
            if (!PesananServerRepository.statusAktif.contains(p.status)) p,
        ];
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppUkuran.tepiHalaman,
                4,
                8,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TabBar(
                      controller: _tab,
                      tabs: [
                        Tab(
                          text: tr(
                            'Aktif (${aktif.length})',
                            'Active (${aktif.length})',
                          ),
                        ),
                        Tab(
                          text: tr(
                            'Riwayat (${riwayat.length})',
                            'History (${riwayat.length})',
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Segarkan', 'Refresh'),
                    onPressed: _memuat ? null : _muat,
                    icon: _memuat
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            if (_galat != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppUkuran.tepiHalaman,
                  8,
                  AppUkuran.tepiHalaman,
                  0,
                ),
                child: Text(
                  tr('Gagal menyegarkan: $_galat', 'Refresh failed: $_galat'),
                  style: AppTeks.jakarta(12.5, warna: AppColors.bahaya),
                ),
              ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  _Daftar(
                    pesanan: aktif,
                    onSegarkan: _muat,
                    kosong: KeadaanKosong(
                      ikon: Icons.confirmation_number_outlined,
                      judul: tr(
                        'Belum ada pesanan aktif',
                        'No active bookings',
                      ),
                      pesan: tr(
                        'Pesan tiket destinasi favoritmu, lalu pantau statusnya di sini.',
                        'Book a ticket to your favorite destination and track it here.',
                      ),
                      labelTombol: tr(
                        'Jelajahi Destinasi',
                        'Explore Destinations',
                      ),
                      onTombol: widget.onBukaJelajah,
                    ),
                  ),
                  _Daftar(
                    pesanan: riwayat,
                    onSegarkan: _muat,
                    kosong: KeadaanKosong(
                      ikon: Icons.history,
                      judul: tr('Belum ada riwayat', 'No history yet'),
                      pesan: tr(
                        'Pesanan yang selesai, dibatalkan, atau gagal akan tampil di sini.',
                        'Completed, cancelled, or failed bookings will appear here.',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Daftar extends StatelessWidget {
  const _Daftar({
    required this.pesanan,
    required this.onSegarkan,
    required this.kosong,
  });

  final List<PesananServer> pesanan;
  final Future<void> Function() onSegarkan;
  final Widget kosong;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onSegarkan,
      child: pesanan.isEmpty
          // ListView supaya tetap bisa ditarik untuk menyegarkan.
          ? ListView(children: [const SizedBox(height: 40), kosong])
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppUkuran.tepiHalaman,
                12,
                AppUkuran.tepiHalaman,
                24,
              ),
              itemCount: pesanan.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  KartuPesananServer(pesanan: pesanan[i]),
            ),
    );
  }
}

/// Kartu satu pesanan di daftar Pesanan Saya.
class KartuPesananServer extends StatelessWidget {
  const KartuPesananServer({super.key, required this.pesanan});
  final PesananServer pesanan;

  @override
  Widget build(BuildContext context) {
    final p = pesanan;
    return KartuPutih(
      padding: EdgeInsets.zero,
      // Material transparan: efek sentuh terlihat di atas kartu putih.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
          onTap: () => Navigator.pushNamed(
            context,
            Rute.detailPesananServer,
            arguments: p,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.kode,
                        style: AppTeks.jakarta(12.5, warna: AppColors.pudar),
                      ),
                    ),
                    LencanaStatusServer(p.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  p.destinasi,
                  style: AppTeks.jakarta(
                    16,
                    tebal: FontWeight.w800,
                    warna: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    '${p.tanggalKunjungan == null ? p.tglKunjung : Format.tanggal(p.tanggalKunjungan!)} • ${p.jumlah} orang',
                    '${p.tanggalKunjungan == null ? p.tglKunjung : Format.tanggal(p.tanggalKunjungan!)} • ${p.jumlah} people',
                  ),
                  style: AppTeks.jakarta(13, warna: AppColors.teks),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.metode,
                        style: AppTeks.inter(12, warna: AppColors.pudar),
                      ),
                    ),
                    Text(
                      Format.rupiah(p.total),
                      style: AppTeks.jakarta(
                        15,
                        tebal: FontWeight.w800,
                        warna: AppColors.primer,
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
