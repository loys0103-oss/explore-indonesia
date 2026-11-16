import 'package:flutter/material.dart';

import '../../../models/kuliner.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/format.dart';
import '../../../widgets/gambar_wisata.dart';
import '../../../widgets/lencana.dart';
import '../../../utils/bahasa.dart';

/// Kartu kuliner di sekitar wisata: foto, nama, lokasi, jarak, deskripsi,
/// kisaran harga, jam buka, dan menu rekomendasi.
/// Hanya informasi (bukan untuk memesan makanan).
class KartuKuliner extends StatelessWidget {
  const KartuKuliner({super.key, required this.kuliner});

  final Kuliner kuliner;

  String get _jarak => kuliner.jarakKm < 1
      ? '${(kuliner.jarakKm * 1000).round()} m'
      : '${kuliner.jarakKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  /// Baris "lokasi • jarak". Data dari admin belum punya lokasi & jarak,
  /// jadi bagian yang kosong tidak ditampilkan (bukan "0 m dari lokasi").
  String? get _barisLokasi {
    final adaJarak = kuliner.jarakKm > 0;
    final adaLokasi = kuliner.lokasi.isNotEmpty;
    if (!adaJarak && !adaLokasi) return null;
    if (!adaJarak) return kuliner.lokasi;
    final jarak = tr('$_jarak dari lokasi', '$_jarak from the site');
    return adaLokasi ? '${kuliner.lokasi} • $jarak' : jarak;
  }

  /// Satu harga kalau min = maks (harga rata-rata dari admin), rentang kalau beda.
  String get _harga => kuliner.hargaMin == kuliner.hargaMaks
      ? tr(
          '± ${Format.harga(kuliner.hargaMin)} / orang',
          '± ${Format.harga(kuliner.hargaMin)} / person',
        )
      : '${Format.harga(kuliner.hargaMin)} - ${Format.harga(kuliner.hargaMaks)}';

  @override
  Widget build(BuildContext context) {
    final k = kuliner;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GambarWisata(
                url: k.foto,
                width: 92,
                height: 92,
                radius: AppUkuran.sudutSedang,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (k.label.isNotEmpty)
                      Lencana(
                        teks: k.label.first,
                        warnaLatar: AppColors.aksenMuda,
                        warnaTeks: AppColors.aksenTua,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      k.nama,
                      style: AppTeks.jakarta(
                        15,
                        tebal: FontWeight.w800,
                        warna: AppColors.navy,
                      ),
                    ),
                    if (_barisLokasi != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        _barisLokasi!,
                        style: AppTeks.inter(11.5, warna: AppColors.teks),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: AppColors.aksen,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          k.jumlahUlasan > 0
                              ? tr(
                                  '${k.rating.toStringAsFixed(1)} (${Format.angkaRingkas(k.jumlahUlasan)} ulasan)',
                                  '${k.rating.toStringAsFixed(1)} (${Format.angkaRingkas(k.jumlahUlasan)} reviews)',
                                )
                              : k.rating.toStringAsFixed(1),
                          style: AppTeks.inter(11.5, warna: AppColors.teks),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (k.deskripsi.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              teksData(k.deskripsi, k.deskripsiEn),
              style: AppTeks.jakarta(13, tinggiBaris: 1.45),
            ),
          ],
          if (k.menuRekomendasi.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              tr('Menu rekomendasi', 'Recommended menu'),
              style: AppTeks.subjudul,
            ),
            const SizedBox(height: 4),
          ],
          for (final m in k.menuRekomendasi)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  const Icon(
                    Icons.restaurant_menu_rounded,
                    size: 15,
                    color: AppColors.primer,
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(m.nama, style: AppTeks.jakarta(13))),
                  Text(
                    Format.harga(m.harga),
                    style: AppTeks.jakarta(
                      13,
                      tebal: FontWeight.w700,
                      warna: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  _harga,
                  style: AppTeks.jakarta(
                    13.5,
                    tebal: FontWeight.w800,
                    warna: AppColors.primer,
                  ),
                ),
              ),
              const Icon(Icons.schedule, size: 14, color: AppColors.pudar),
              const SizedBox(width: 4),
              Text(k.jamBuka, style: AppTeks.kecil),
            ],
          ),
        ],
      ),
    );
  }
}
