import 'package:flutter/material.dart';

import '../data/offline_repository.dart';
import '../data/status_koneksi.dart';
import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../utils/bahasa.dart';
import '../utils/format.dart';
import 'lencana.dart';

/// Lencana kecil "Online" (hijau) / "Offline" (merah) yang ikut berubah
/// otomatis saat jaringan putus atau tersambung lagi.
class LencanaKoneksi extends StatelessWidget {
  const LencanaKoneksi({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StatusKoneksi.instance,
      builder: (context, _) => StatusKoneksi.instance.online
          ? Lencana.sukses(
              key: const ValueKey('lencana-online'),
              teks: 'Online',
              ikon: Icons.wifi_rounded,
            )
          : Lencana.bahaya(
              key: const ValueKey('lencana-offline'),
              teks: 'Offline',
              ikon: Icons.wifi_off_rounded,
            ),
    );
  }
}

/// Pita tipis "Anda Sedang Offline" di atas SEMUA halaman.
/// Hanya muncul saat offline; saat online tidak memakan tempat sama sekali.
class PitaOffline extends StatelessWidget {
  const PitaOffline({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StatusKoneksi.instance,
      builder: (context, _) {
        if (StatusKoneksi.instance.online) return const SizedBox.shrink();
        return Material(
          color: AppColors.navy,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    size: 16,
                    color: AppColors.putih,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      tr(
                        'Anda Sedang Offline • data tersimpan tetap bisa dibuka',
                        'You Are Offline • saved data can still be opened',
                      ),
                      key: const ValueKey('pita-offline'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTeks.inter(
                        12,
                        tebal: FontWeight.w600,
                        warna: AppColors.putih,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Membungkus semua halaman: [PitaOffline] di atas, halaman di bawahnya.
/// Saat pita tampil, jarak aman atas (poni HP) sudah dipakai pita, jadi
/// halaman tidak perlu menambah jarak itu lagi.
class BingkaiOffline extends StatelessWidget {
  const BingkaiOffline({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StatusKoneksi.instance,
      builder: (context, _) {
        final offline = !StatusKoneksi.instance.online;
        return Column(
          children: [
            const PitaOffline(),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: offline,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Kunci "pengeras suara" global, supaya pemberitahuan koneksi bisa muncul
/// di halaman mana pun (dipasang di MaterialApp, lihat main.dart).
final kunciPesanGlobal = GlobalKey<ScaffoldMessengerState>();

/// Saat internet kembali: beri tahu pengguna, lalu sinkronkan data offline
/// yang tersimpan dengan data terbaru server. Dipanggil sekali di main().
void pasangSinkronSaatOnline() {
  StatusKoneksi.instance.saatKembaliOnline(() async {
    void umumkan(String teks, {bool gagal = false}) {
      kunciPesanGlobal.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(teks),
            backgroundColor: gagal ? AppColors.bahaya : AppColors.sukses,
            duration: const Duration(seconds: 3),
          ),
        );
    }

    final repo = OfflineRepository.instance;
    if (repo.kosong) {
      umumkan(
        tr('Koneksi internet sudah tersedia.', 'Internet connection is back.'),
      );
      return;
    }
    umumkan(
      tr(
        'Koneksi internet sudah tersedia. Memeriksa pembaruan data offline...',
        'Internet connection is back. Checking offline data for updates...',
      ),
    );
    try {
      final hasil = await repo.perbaruiSemua();
      umumkan(
        hasil.gagal == 0
            ? tr(
                'Data offline sudah disinkronkan (${Format.tanggalJam(hasil.waktu)}).',
                'Offline data synced (${Format.tanggalJam(hasil.waktu)}).',
              )
            : tr(
                'Sinkronisasi selesai: ${hasil.gagal} item gagal, data lama tetap disimpan.',
                'Sync finished: ${hasil.gagal} items failed, old data is kept.',
              ),
        gagal: hasil.gagal > 0,
      );
    } on OfflineException catch (e) {
      umumkan(e.pesan, gagal: true);
    }
  });
}
