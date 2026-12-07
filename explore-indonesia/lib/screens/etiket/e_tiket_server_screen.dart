import 'package:flutter/material.dart';

import '../../data/offline_repository.dart';
import '../../data/pemesanan_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../models/pesanan_server.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/lencana.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/qr_demo.dart';

/// E-Tiket dari server (Langkah 7 Bagian C). Argumen: [PesananServer].
///
/// Isinya SELALU diambil dari server (GET /akun/pemesanan/{id}/etiket).
/// Server hanya memberi e-tiket untuk pesanan "Dikonfirmasi" (berlaku) atau
/// "Selesai" (sudah dipakai). Jadi pesanan yang belum dibayar atau sudah
/// dibatalkan tidak pernah menampilkan e-tiket.
class ETiketServerScreen extends StatefulWidget {
  const ETiketServerScreen({super.key});

  @override
  State<ETiketServerScreen> createState() => _ETiketServerScreenState();
}

class _ETiketServerScreenState extends State<ETiketServerScreen> {
  PesananServer? _pesanan;
  Future<ETiketServer>? _tiket;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pesanan == null) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is PesananServer) {
        _pesanan = arg;
        _tiket = PesananServerRepository.instance.ambilETiket(arg.id);
      }
    }
  }

  void _cobaLagi() => setState(
    () => _tiket = PesananServerRepository.instance.ambilETiket(_pesanan!.id),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('E-Tiket', 'E-Ticket'))),
      body: _tiket == null
          ? Center(
              child: Text(
                tr('Data pesanan tidak ditemukan.', 'Booking data not found.'),
              ),
            )
          : FutureBuilder<ETiketServer>(
              future: _tiket,
              builder: (context, hasil) {
                if (hasil.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (hasil.hasError) {
                  final e = hasil.error;
                  return KeadaanKosong(
                    ikon: Icons.confirmation_number_outlined,
                    judul: tr(
                      'E-tiket belum tersedia',
                      'E-ticket not available',
                    ),
                    pesan: e is PemesananException
                        ? e.pesan
                        : tr(
                            'E-tiket gagal dimuat.',
                            'The e-ticket could not be loaded.',
                          ),
                    labelTombol: tr('Coba Lagi', 'Try Again'),
                    onTombol: _cobaLagi,
                  );
                }
                return _Tiket(tiket: hasil.data!, pesanan: _pesanan!);
              },
            ),
    );
  }
}

class _Tiket extends StatelessWidget {
  const _Tiket({required this.tiket, required this.pesanan});
  final ETiketServer tiket;
  final PesananServer pesanan;

  @override
  Widget build(BuildContext context) {
    final t = tiket;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppUkuran.tepiHalaman,
        8,
        AppUkuran.tepiHalaman,
        24,
      ),
      children: [
        KartuPutih(
          child: Column(
            children: [
              Text(
                t.destinasi,
                textAlign: TextAlign.center,
                style: AppTeks.jakarta(
                  18,
                  tebal: FontWeight.w800,
                  warna: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              t.berlaku
                  ? Lencana(
                      teks: tr('Berlaku', 'Valid'),
                      warnaLatar: AppColors.suksesMuda,
                      warnaTeks: AppColors.sukses,
                      ikon: Icons.verified_outlined,
                    )
                  : Lencana(
                      teks: tr('Sudah digunakan', 'Already used'),
                      warnaLatar: AppColors.abuBiru,
                      warnaTeks: AppColors.teks,
                      ikon: Icons.history,
                    ),
              const SizedBox(height: 16),
              // QR dipakai petugas untuk mencocokkan kode booking.
              Opacity(
                opacity: t.berlaku ? 1 : 0.35,
                child: QrDemo(isi: t.isiQr),
              ),
              const SizedBox(height: 16),
              Text(
                tr('Kode Booking', 'Booking Code'),
                style: AppTeks.jakarta(12.5, warna: AppColors.pudar),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      t.kode,
                      style: AppTeks.jakarta(
                        22,
                        tebal: FontWeight.w800,
                        warna: AppColors.primer,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Salin kode booking', 'Copy booking code'),
                    onPressed: () => salinTeks(
                      context,
                      t.kode,
                      pesan: tr(
                        'Kode booking disalin.',
                        'Booking code copied.',
                      ),
                    ),
                    icon: const Icon(Icons.copy, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KartuPutih(
          judul: tr('Detail Kunjungan', 'Visit Details'),
          ikonJudul: Icons.event_available_outlined,
          child: Column(
            children: [
              BarisRincian(
                label: tr('Tanggal', 'Date'),
                nilai: t.tanggalKunjungan == null
                    ? t.tglKunjung
                    : Format.tanggal(t.tanggalKunjungan!),
              ),
              BarisRincian(
                label: tr('Pengunjung', 'Visitors'),
                nilai: tr('${t.jumlah} orang', '${t.jumlah} people'),
              ),
              BarisRincian(label: tr('Atas nama', 'Name'), nilai: t.nama),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          t.berlaku
              ? tr(
                  'Tunjukkan kode booking ini kepada petugas di pintu masuk pada hari kunjungan.',
                  'Show this booking code to the staff at the entrance on the visit day.',
                )
              : tr(
                  'Kunjungan ini sudah selesai. E-tiket tidak bisa dipakai lagi.',
                  'This visit is complete. The e-ticket can no longer be used.',
                ),
          textAlign: TextAlign.center,
          style: AppTeks.kecil,
        ),
        const SizedBox(height: 16),
        _SimpanOffline(pesanan: pesanan),
      ],
    );
  }
}

/// Tombol Mode Perjalanan Offline: simpan salinan e-tiket ini di perangkat.
class _SimpanOffline extends StatefulWidget {
  const _SimpanOffline({required this.pesanan});
  final PesananServer pesanan;

  @override
  State<_SimpanOffline> createState() => _SimpanOfflineState();
}

class _SimpanOfflineState extends State<_SimpanOffline> {
  bool _menyimpan = false;

  Future<void> _simpan() async {
    setState(() => _menyimpan = true);
    try {
      await OfflineRepository.instance.simpanTiket(widget.pesanan);
      if (mounted) {
        tampilkanPesan(
          context,
          tr(
            'E-tiket tersimpan. Bisa dibuka tanpa internet di Mode Perjalanan Offline.',
            'E-ticket saved. Open it without internet in Offline Travel Mode.',
          ),
        );
      }
    } on OfflineException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OfflineRepository.instance,
      builder: (context, _) {
        final tersimpan = OfflineRepository.instance.tiketTersimpan(
          widget.pesanan.id,
        );
        if (_menyimpan) return const LinearProgressIndicator(minHeight: 6);
        return tersimpan
            ? OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(
                  context,
                  Rute.eTiketOffline,
                  arguments: widget.pesanan.id,
                ),
                icon: const Icon(Icons.offline_pin_rounded),
                label: Text(
                  tr(
                    'Tersimpan untuk Offline • Buka',
                    'Saved for Offline • Open',
                  ),
                ),
              )
            : FilledButton.tonalIcon(
                key: const ValueKey('simpan-etiket-offline'),
                onPressed: _simpan,
                icon: const Icon(Icons.download_for_offline_outlined),
                label: Text(
                  tr('Download untuk Offline', 'Download for Offline'),
                ),
              );
      },
    );
  }
}
