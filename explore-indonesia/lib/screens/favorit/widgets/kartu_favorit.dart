import 'package:flutter/material.dart';

import '../../../models/wisata.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/format.dart';
import '../../../widgets/gambar_wisata.dart';
import '../../../widgets/tombol_favorit.dart';
import '../../../utils/bahasa.dart';

/// Kartu kecil untuk kisi 2 kolom di halaman Favorit (design/Favorites.png).
///
///  [foto + label kategori + ♥]
///  📍 Papua Barat      ★ 4.9
///  Raja Ampat
///  Mulai dari
///  Rp 350.000/org
///  [ Pesan → ]
class KartuFavorit extends StatelessWidget {
  const KartuFavorit({
    super.key,
    required this.wisata,
    required this.namaKategori,
    required this.onTap,
    required this.onHapusFavorit,
    required this.onPesan,
    this.sedangMemuat = false,
  });

  final Wisata wisata;
  final String namaKategori;
  final VoidCallback onTap;
  final VoidCallback onHapusFavorit;
  final VoidCallback onPesan;
  final bool sedangMemuat;

  /// Tinggi kartu (dipakai GridView supaya semua kartu sama tinggi).
  static const tinggi = 300.0;

  @override
  Widget build(BuildContext context) {
    final w = wisata;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 120,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GambarWisata(url: w.fotoUtama, radius: 0),
                    Positioned(
                      left: 8,
                      top: 8,
                      right: 48,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.putih,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            namaKategori,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTeks.inter(
                              11,
                              tebal: FontWeight.w600,
                              warna: AppColors.navy,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: TombolFavorit(aktif: true, onTap: onHapusFavorit),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: AppColors.primer,
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              w.lokasi,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTeks.inter(11.5, warna: AppColors.teks),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.aksenMuda,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '★ ${w.rating.toStringAsFixed(1)}',
                              style: AppTeks.inter(
                                11,
                                tebal: FontWeight.w700,
                                warna: AppColors.aksenTua,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        w.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTeks.jakarta(
                          16,
                          tebal: FontWeight.w800,
                          warna: AppColors.navy,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        tr('Mulai dari', 'From'),
                        style: AppTeks.inter(11, warna: AppColors.pudar),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text.rich(
                          TextSpan(
                            text: Format.harga(w.hargaMulai),
                            style: AppTeks.jakarta(
                              15,
                              tebal: FontWeight.w800,
                              warna: AppColors.primer,
                            ),
                            children: [
                              TextSpan(
                                text: tr('/org', '/pax'),
                                style: AppTeks.inter(
                                  11.5,
                                  warna: AppColors.teks,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 36,
                        child: FilledButton(
                          onPressed: sedangMemuat ? null : onPesan,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primer,
                            shape: const StadiumBorder(),
                            padding: EdgeInsets.zero,
                          ),
                          child: sedangMemuat
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.putih,
                                  ),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      tr('Pesan', 'Book'),
                                      style: AppTeks.jakarta(
                                        13,
                                        tebal: FontWeight.w700,
                                        warna: AppColors.putih,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.arrow_forward, size: 16),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
