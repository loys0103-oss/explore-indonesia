import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../utils/bahasa.dart';

/// Satu menu di navigasi bawah.
class _MenuNavigasi {
  const _MenuNavigasi(this.label, this.labelInggris, this.ikon, this.ikonAktif);
  final String label;
  final String labelInggris;
  final IconData ikon; // ikon garis (saat tidak dipilih)
  final IconData ikonAktif; // ikon penuh (saat dipilih)
}

/// Navigasi bawah dengan 5 menu: Beranda, Jelajah, Pesanan, Favorit, Profil.
///
/// Catatan perbedaan dengan desain: di gambar desain menu ke-3 adalah "Tips",
/// tetapi instruksi proyek meminta menu "Pesanan". Kita ikuti instruksi,
/// dengan gaya tampilan (warna, ukuran, ikon garis) tetap sesuai desain.
class NavigasiBawah extends StatelessWidget {
  const NavigasiBawah({
    super.key,
    required this.indeksAktif,
    required this.onPilih,
  });

  final int indeksAktif; // 0 = Beranda, 1 = Jelajah, dst.
  final ValueChanged<int> onPilih;

  static const _menu = [
    _MenuNavigasi('Beranda', 'Home', Icons.home_outlined, Icons.home_rounded),
    _MenuNavigasi('Jelajah', 'Explore', Icons.explore_outlined, Icons.explore),
    _MenuNavigasi(
      'Pesanan',
      'Bookings',
      Icons.confirmation_number_outlined,
      Icons.confirmation_number,
    ),
    _MenuNavigasi(
      'Favorit',
      'Favorites',
      Icons.favorite_border,
      Icons.favorite,
    ),
    _MenuNavigasi('Profil', 'Profile', Icons.person_outline, Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      // SafeArea = jangan tertutup garis gestur di bawah layar HP.
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < _menu.length; i++)
                Expanded(child: _tombolMenu(i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tombolMenu(int i) {
    final menu = _menu[i];
    final label = tr(menu.label, menu.labelInggris);
    final aktif = i == indeksAktif;
    // Aktif: biru primer #004AC6. Tidak aktif: abu netral.
    final warna = aktif ? AppColors.primer : AppColors.pudar;

    return InkWell(
      onTap: () => onPilih(i),
      child: Semantics(
        selected: aktif,
        button: true,
        label: label,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(aktif ? menu.ikonAktif : menu.ikon, color: warna, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTeks.jakarta(11, tebal: FontWeight.w700, warna: warna),
            ),
          ],
        ),
      ),
    );
  }
}
