import 'package:flutter/material.dart';

import '../models/wisata.dart';
import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';
import '../utils/format.dart';
import 'gambar_wisata.dart';
import 'label_rating.dart';
import 'lencana.dart';
import 'tombol_favorit.dart';
import '../utils/bahasa.dart';

/// Kartu wisata seperti di Beranda bagian "Destinasi Populer" (design/home.png):
///
///  ┌──────────────────────┐
///  │ [foto]            ♡  │
///  │ ★ 4.9 (1,2rb)        │
///  ├──────────────────────┤
///  │ ⌖ Papua Barat        │
///  │ Raja Ampat           │
///  │ [Kepulauan Karst]    │
///  ├──────────────────────┤
///  │ Mulai dari  [Detail→]│
///  │ Rp350.000            │
///  └──────────────────────┘
class KartuWisata extends StatelessWidget {
  const KartuWisata({
    super.key,
    required this.wisata,
    required this.onTap,
    required this.favorit,
    required this.onFavorit,
    this.lebar = 256,
  });

  final Wisata wisata;
  final VoidCallback onTap; // biasanya membuka halaman Detail Wisata
  final bool favorit;
  final VoidCallback onFavorit;
  final double lebar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: lebar,
      // Potong isi kartu (termasuk foto) mengikuti sudut kartu yang melengkung.
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      // Material + InkWell = supaya ada efek riak saat kartu disentuh.
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min, // tinggi kartu = tinggi isinya
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Foto + rating + tombol hati ----
              Stack(
                children: [
                  GambarWisata(
                    url: wisata.fotoUtama,
                    width: lebar,
                    height: 160,
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: TombolFavorit(aktif: favorit, onTap: onFavorit),
                  ),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: LabelRating(
                      rating: wisata.rating,
                      jumlahUlasan: wisata.jumlahUlasan,
                    ),
                  ),
                ],
              ),

              // ---- Lokasi, nama, ringkasan ----
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.primer,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            wisata.lokasi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTeks.inter(12, warna: AppColors.teks),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      wisata.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTeks.judulKartu,
                    ),
                    const SizedBox(height: 6),
                    Lencana(
                      teks: teksData(wisata.ringkasan, wisata.ringkasanEn),
                    ),
                  ],
                ),
              ),

              // ---- Harga ----
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.garis)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('Mulai dari', 'From'), style: AppTeks.kecil),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              Format.harga(wisata.hargaMulai),
                              style: AppTeks.harga,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TombolDetail(onTap: onTap),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol kecil "Detail →" berbentuk pil biru muda (design/destinasi.png).
/// Dipakai di KartuWisata dan KartuWisataLebar.
class TombolDetail extends StatelessWidget {
  const TombolDetail({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primerMuda,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Detail',
                style: AppTeks.jakarta(
                  13,
                  tebal: FontWeight.w700,
                  warna: AppColors.primer,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: AppColors.primer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
