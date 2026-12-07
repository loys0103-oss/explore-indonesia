import 'package:flutter/material.dart';

import '../data/offline_repository.dart';
import '../data/status_koneksi.dart';
import '../rute.dart';
import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';
import '../utils/bahasa.dart';
import '../utils/format.dart';
import 'pesan_singkat.dart';

/// Kotak "Download untuk Offline" untuk satu destinasi (dipakai di halaman
/// Detail Wisata dan Mode Perjalanan Offline).
///
/// - Belum diunduh: tombol "Download untuk Offline".
/// - Sedang diunduh: garis progres + keterangan langkahnya.
/// - Sudah diunduh: tanda "Tersimpan untuk offline" + tombol Buka & Perbarui.
class TombolUnduhOffline extends StatefulWidget {
  const TombolUnduhOffline({
    super.key,
    required this.destinasiId,
    this.ringkas = false,
  });

  final int destinasiId;

  /// true = versi kecil satu baris (untuk daftar di halaman Mode Offline).
  final bool ringkas;

  @override
  State<TombolUnduhOffline> createState() => _TombolUnduhOfflineState();
}

class _TombolUnduhOfflineState extends State<TombolUnduhOffline> {
  double? _progres; // null = tidak sedang mengunduh
  String _langkah = '';

  Future<void> _unduh() async {
    setState(() {
      _progres = 0.05;
      _langkah = tr('Menyiapkan...', 'Preparing...');
    });
    try {
      final d = await OfflineRepository.instance.unduhDestinasi(
        widget.destinasiId,
        progres: (nilai, teks) {
          if (mounted) {
            setState(() {
              _progres = nilai;
              _langkah = teks;
            });
          }
        },
      );
      if (!mounted) return;
      tampilkanPesan(
        context,
        tr(
          '${d.nama} berhasil disimpan untuk offline.',
          '${d.nama} saved for offline use.',
        ),
      );
    } on OfflineException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    } catch (_) {
      if (mounted) {
        tampilkanPesan(
          context,
          tr(
            'Gagal menyimpan untuk offline. Coba lagi.',
            'Could not save for offline use. Please try again.',
          ),
          gagal: true,
        );
      }
    } finally {
      if (mounted) setState(() => _progres = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        OfflineRepository.instance,
        StatusKoneksi.instance,
      ]),
      builder: (context, _) {
        final tersimpan = OfflineRepository.instance.cariDestinasi(
          widget.destinasiId,
        );
        final online = StatusKoneksi.instance.online;

        if (_progres != null) return _sedangMengunduh();
        if (widget.ringkas) return _versiRingkas(tersimpan != null, online);

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tersimpan != null
                ? AppColors.suksesMuda
                : AppColors.primerMuda,
            borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    tersimpan != null
                        ? Icons.offline_pin_rounded
                        : Icons.download_for_offline_outlined,
                    color: tersimpan != null
                        ? AppColors.sukses
                        : AppColors.primer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tersimpan != null
                          ? tr(
                              'Tersimpan untuk offline • diperbarui ${Format.tanggalJam(tersimpan.diperbaruiPada)}',
                              'Saved for offline • updated ${Format.tanggalJam(tersimpan.diperbaruiPada)}',
                            )
                          : tr(
                              'Simpan info destinasi, rencana perjalanan, dan e-tiket agar bisa dibuka tanpa internet.',
                              'Save destination info, trip plans, and e-tickets to open them without internet.',
                            ),
                      style: AppTeks.jakarta(
                        13,
                        warna: tersimpan != null
                            ? AppColors.sukses
                            : AppColors.teks,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (tersimpan == null)
                    FilledButton.icon(
                      key: const ValueKey('tombol-unduh-offline'),
                      onPressed: online ? _unduh : null,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(
                        tr('Download untuk Offline', 'Download for Offline'),
                      ),
                    )
                  else ...[
                    FilledButton.tonalIcon(
                      onPressed: () => Navigator.pushNamed(
                        context,
                        Rute.infoOffline,
                        arguments: widget.destinasiId,
                      ),
                      icon: const Icon(Icons.menu_book_outlined, size: 18),
                      label: Text(tr('Buka Informasi', 'Open Info')),
                    ),
                    OutlinedButton.icon(
                      // Tema aplikasi membuat tombol bergaris selebar layar;
                      // di sini dibuat seukuran isinya supaya sejajar.
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        textStyle: AppTeks.jakarta(14, tebal: FontWeight.w600),
                      ),
                      onPressed: online ? _unduh : null,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(tr('Perbarui Data', 'Update Data')),
                    ),
                  ],
                ],
              ),
              if (!online)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    tr(
                      'Sambungkan internet untuk mengunduh.',
                      'Connect to the internet to download.',
                    ),
                    style: AppTeks.kecil,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _versiRingkas(bool tersimpan, bool online) {
    if (tersimpan) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.offline_pin_rounded, color: AppColors.sukses),
          const SizedBox(width: 4),
          Text(
            tr('Tersimpan', 'Saved'),
            style: AppTeks.inter(
              12,
              tebal: FontWeight.w700,
              warna: AppColors.sukses,
            ),
          ),
        ],
      );
    }
    return IconButton.filledTonal(
      key: ValueKey('unduh-offline-${widget.destinasiId}'),
      tooltip: tr('Download untuk Offline', 'Download for Offline'),
      onPressed: online ? _unduh : null,
      icon: const Icon(Icons.download_rounded),
    );
  }

  Widget _sedangMengunduh() {
    return Column(
      key: const ValueKey('progres-unduh-offline'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: widget.ringkas ? 90 : double.infinity,
          child: LinearProgressIndicator(
            value: _progres,
            minHeight: 6,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        if (!widget.ringkas) ...[
          const SizedBox(height: 6),
          Text(_langkah, style: AppTeks.kecil),
        ],
      ],
    );
  }
}
