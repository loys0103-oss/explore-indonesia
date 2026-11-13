import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';

/// Foto profil bulat. Kalau pengguna belum punya foto, tampilkan
/// inisial nama (misal "Sarah Amanda" -> "SA").
class AvatarPengguna extends StatelessWidget {
  const AvatarPengguna({
    super.key,
    required this.nama,
    this.foto,
    this.fotoByte,
    this.ukuran = 40,
  });

  final String nama;
  final String? foto; // URL foto dari API (nanti)

  /// Foto yang dipilih pengguna dari komputer (Edit Profil).
  final Uint8List? fotoByte;
  final double ukuran;

  String get _inisial {
    final kata = nama.trim().split(RegExp(r'\s+')).where((k) => k.isNotEmpty);
    final huruf = kata.take(2).map((k) => k[0].toUpperCase()).join();
    return huruf.isEmpty ? '?' : huruf;
  }

  @override
  Widget build(BuildContext context) {
    final ImageProvider? gambar = fotoByte != null
        ? MemoryImage(fotoByte!)
        : (foto != null && foto!.startsWith('http'))
        ? NetworkImage(foto!)
        : null;
    final adaFoto = gambar != null;
    return Container(
      width: ukuran,
      height: ukuran,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: AppColors.putih, // garis putih di tepi, seperti desain
        shape: BoxShape.circle,
      ),
      child: CircleAvatar(
        backgroundColor: AppColors.primerLembut,
        backgroundImage: gambar,
        child: adaFoto
            ? null
            : Text(
                _inisial,
                style: AppTeks.jakarta(
                  ukuran * 0.34,
                  tebal: FontWeight.w800,
                  warna: AppColors.primer,
                ),
              ),
      ),
    );
  }
}
