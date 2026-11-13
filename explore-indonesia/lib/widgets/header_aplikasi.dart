import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import 'avatar_pengguna.dart';
import 'logo_aplikasi.dart';
import '../utils/bahasa.dart';

/// Header di bagian atas setiap tab (design/home.png, destinasi.png, profil.png):
///
///  [logo] Beranda              🔍  🔔•  (SA)
///         Jelajahi Nusantara
class HeaderAplikasi extends StatelessWidget {
  const HeaderAplikasi({
    super.key,
    required this.judul,
    required this.namaPengguna,
    required this.onCari,
    required this.onNotifikasi,
    required this.onProfil,
    this.subjudul,
    this.fotoByte,
    this.jumlahBelumDibaca = 0,
  });

  final String judul;
  final String? subjudul; // kosong = "Jelajahi Nusantara"
  final String namaPengguna;
  final VoidCallback onCari;
  final VoidCallback onNotifikasi;
  final VoidCallback onProfil;
  final Uint8List? fotoByte;

  /// Titik di lonceng hanya muncul kalau ada notifikasi belum dibaca.
  final int jumlahBelumDibaca;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        children: [
          const LogoMini(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  judul,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(
                    18,
                    tebal: FontWeight.w800,
                    warna: AppColors.navy,
                  ),
                ),
                Text(
                  subjudul ??
                      tr('Jelajahi Nusantara', 'Explore the Archipelago'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.inter(12, warna: AppColors.teks),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: tr('Cari destinasi', 'Search destinations'),
            onPressed: onCari,
            icon: const Icon(Icons.search_rounded, color: AppColors.navy),
          ),
          IconButton(
            tooltip: tr('Notifikasi', 'Notifications'),
            onPressed: onNotifikasi,
            icon: Badge(
              isLabelVisible: jumlahBelumDibaca > 0,
              smallSize: 8,
              backgroundColor: AppColors.primer,
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.navy,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Tooltip(
            message: tr('Profil', 'Profile'),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onProfil,
              child: AvatarPengguna(nama: namaPengguna, fotoByte: fotoByte),
            ),
          ),
        ],
      ),
    );
  }
}
