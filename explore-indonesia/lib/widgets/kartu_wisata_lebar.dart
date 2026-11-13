import 'package:flutter/material.dart';

import '../models/wisata.dart';
import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';
import '../utils/format.dart';
import 'gambar_wisata.dart';
import 'kartu_wisata.dart';
import 'lencana.dart';
import 'tombol_favorit.dart';
import '../utils/bahasa.dart';

/// Kartu wisata selebar layar untuk daftar Jelajah (design/destinasi.png):
///
///  ┌──────────────────────────────┐
///  │ [Gunung][Petualangan]     ♡  │
///  │          [foto]              │
///  │ ⌖ Jawa Timur                 │
///  ├──────────────────────────────┤
///  │ TN Bromo Tengger   ★4.9(2.150)│
///  │ Pemandangan kaldera...       │
///  │ Tiket mulai        [Detail→] │
///  │ Rp 75.000                    │
///  └──────────────────────────────┘
///
/// Berbeda dengan KartuWisata (kartu kecil untuk deretan geser di Beranda),
/// kartu ini menampilkan kategori dan deskripsi, sesuai desain halaman Jelajah.
class KartuWisataLebar extends StatelessWidget {
  const KartuWisataLebar({
    super.key,
    required this.wisata,
    required this.namaKategori,
    required this.favorit,
    required this.onTap,
    required this.onFavorit,
  });

  final Wisata wisata;
  final String namaKategori; // misal "Gunung" atau "Pantai"
  final bool favorit;
  final VoidCallback onTap;
  final VoidCallback onFavorit;

  @override
  Widget build(BuildContext context) {
    // Label kedua (selain kategori), misal "Petualangan" atau "UNESCO".
    final labelLain = wisata.label
        .where((l) => l.toLowerCase() != namaKategori.toLowerCase())
        .take(1);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Foto + label kategori + hati + lokasi ----
              SizedBox(
                height: 180,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GambarWisata(url: wisata.fotoUtama),
                    // Bayangan bawah agar tulisan lokasi terbaca.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            AppColors.navy.withValues(alpha: 0.6),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      right: 60,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Lencana(
                            teks: trNama(namaKategori),
                            warnaLatar: AppColors.primer,
                            warnaTeks: AppColors.putih,
                          ),
                          for (final l in labelLain)
                            Lencana(
                              teks: trNama(l),
                              warnaLatar: AppColors.aksenMuda,
                              warnaTeks: AppColors.aksenTua,
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: TombolFavorit(aktif: favorit, onTap: onFavorit),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 10,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: AppColors.aksen,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              wisata.lokasi,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTeks.jakarta(
                                13,
                                tebal: FontWeight.w600,
                                warna: AppColors.putih,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ---- Nama, rating, deskripsi, harga ----
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            wisata.nama,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTeks.judulKartu,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _PilRating(wisata: wisata),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      teksData(wisata.deskripsi, wisata.deskripsiEn),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTeks.jakarta(13.5, tinggiBaris: 1.45),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('Tiket mulai', 'Tickets from'),
                                style: AppTeks.kecil,
                              ),
                              Text(
                                Format.harga(wisata.hargaMulai),
                                style: AppTeks.jakarta(
                                  18,
                                  tebal: FontWeight.w800,
                                  warna: AppColors.primer,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TombolDetail(onTap: onTap),
                      ],
                    ),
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

class _PilRating extends StatelessWidget {
  const _PilRating({required this.wisata});
  final Wisata wisata;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.latarLembut,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 15, color: AppColors.aksen),
          const SizedBox(width: 3),
          Text(
            wisata.rating.toStringAsFixed(1),
            style: AppTeks.jakarta(
              12.5,
              tebal: FontWeight.w700,
              warna: AppColors.navy,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            '(${Format.angka(wisata.jumlahUlasan)})',
            style: AppTeks.inter(11, warna: AppColors.teks),
          ),
        ],
      ),
    );
  }
}
