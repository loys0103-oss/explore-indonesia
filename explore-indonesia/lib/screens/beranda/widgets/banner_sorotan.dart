import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/wisata.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../widgets/gambar_wisata.dart';
import '../../../widgets/lencana.dart';
import '../../../widgets/onboarding/indikator_halaman.dart';
import '../../../utils/bahasa.dart';

/// Banner besar di Beranda yang bisa digeser (design/home.png).
///
/// - Bergeser otomatis setiap 5 detik, dan bisa digeser manual.
/// - Tombol "Jelajahi Sekarang" membuka destinasi pada banner tersebut.
///
/// Perbedaan dengan desain: label "Diskon 30%" tidak dipakai karena data
/// promo belum ada. Isi banner = destinasi dengan rating tertinggi.
class BannerSorotan extends StatefulWidget {
  const BannerSorotan({super.key, required this.daftar, required this.onBuka});

  final List<Wisata> daftar;
  final ValueChanged<Wisata> onBuka;

  @override
  State<BannerSorotan> createState() => _BannerSorotanState();
}

class _BannerSorotanState extends State<BannerSorotan> {
  final _pengendali = PageController();
  int _aktif = 0;
  Timer? _otomatis;

  static const _tinggi = 210.0;

  @override
  void initState() {
    super.initState();
    if (widget.daftar.length > 1) {
      _otomatis = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!_pengendali.hasClients) return;
        _keHalaman((_aktif + 1) % widget.daftar.length);
      });
    }
  }

  @override
  void dispose() {
    _otomatis?.cancel();
    _pengendali.dispose();
    super.dispose();
  }

  void _keHalaman(int i) => _pengendali.animateToPage(
    i,
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: _tinggi,
          child: PageView.builder(
            controller: _pengendali,
            itemCount: widget.daftar.length,
            onPageChanged: (i) => setState(() => _aktif = i),
            itemBuilder: (context, i) => _SatuBanner(
              wisata: widget.daftar[i],
              onBuka: () => widget.onBuka(widget.daftar[i]),
            ),
          ),
        ),
        if (widget.daftar.length > 1) ...[
          const SizedBox(height: 4),
          Center(
            child: IntrinsicWidth(
              child: IndikatorHalaman(
                jumlah: widget.daftar.length,
                aktif: _aktif,
                onPilih: _keHalaman,
                warnaAktif: AppColors.primer,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SatuBanner extends StatelessWidget {
  const _SatuBanner({required this.wisata, required this.onBuka});
  final Wisata wisata;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GambarWisata(url: wisata.fotoUtama),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [
                  AppColors.navy.withValues(alpha: 0.85),
                  AppColors.navy.withValues(alpha: 0.1),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Wrap(
                  spacing: 6,
                  children: [
                    Lencana(
                      teks: tr('Rekomendasi', 'Recommended'),
                      warnaLatar: AppColors.bintang,
                      warnaTeks: AppColors.putih,
                    ),
                    Lencana(
                      teks: '★ ${wisata.rating.toStringAsFixed(1)}',
                      warnaLatar: AppColors.putih.withValues(alpha: 0.25),
                      warnaTeks: AppColors.putih,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Liburan Seru ke ${wisata.nama}',
                    'A Fun Trip to ${wisata.nama}',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(
                    20,
                    tebal: FontWeight.w800,
                    warna: AppColors.putih,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  teksData(wisata.deskripsi, wisata.deskripsiEn),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(
                    13,
                    warna: AppColors.putih.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onBuka,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.putih,
                    foregroundColor: AppColors.primer,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(0, 38),
                    shape: const StadiumBorder(),
                    textStyle: AppTeks.jakarta(13.5, tebal: FontWeight.w700),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tr('Jelajahi Sekarang', 'Explore Now')),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
