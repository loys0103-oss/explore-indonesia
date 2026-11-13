import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../utils/bahasa.dart';

/// Kotak isian dengan judul di atasnya, seperti di halaman Login & Daftar:
///
///   Email atau Nomor Telepon      <- label
///   [ Masukkan email ...      ]   <- kotak isian
///
/// [validator] = fungsi pemeriksa isian. Kembalikan teks pesan error
/// kalau isian salah, atau null kalau isian sudah benar.
class KolomIsian extends StatefulWidget {
  const KolomIsian({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.validator,
    this.kataSandi = false,
    this.keyboardType,
    this.ikonAwal,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.aktif = true,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller; // "wadah" untuk membaca isian
  final String? Function(String?)? validator;
  final bool kataSandi; // true = huruf disembunyikan jadi titik-titik
  final TextInputType? keyboardType;
  final IconData? ikonAwal;
  final TextInputAction? textInputAction;

  /// Dijalankan saat tombol Enter/"Selesai" di keyboard ditekan.
  final ValueChanged<String>? onSubmitted;

  /// Petunjuk untuk pengisian otomatis browser (misal email tersimpan).
  final Iterable<String>? autofillHints;

  /// false = kotak tidak bisa diketik (misal saat proses login berjalan).
  final bool aktif;

  @override
  State<KolomIsian> createState() => _KolomIsianState();
}

class _KolomIsianState extends State<KolomIsian> {
  // Untuk kata sandi: apakah huruf sedang disembunyikan?
  late bool _sembunyikan = widget.kataSandi;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AppTeks.subjudul),
        const SizedBox(height: 8),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          obscureText: _sembunyikan,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: widget.onSubmitted,
          autofillHints: widget.autofillHints,
          enabled: widget.aktif,
          style: AppTeks.jakarta(15, warna: AppColors.navy),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.ikonAwal == null
                ? null
                : Icon(widget.ikonAwal, color: AppColors.pudar, size: 20),
            // Tombol mata untuk melihat/menyembunyikan kata sandi.
            suffixIcon: widget.kataSandi
                ? IconButton(
                    tooltip: _sembunyikan
                        ? tr('Tampilkan kata sandi', 'Show password')
                        : tr('Sembunyikan kata sandi', 'Hide password'),
                    icon: Icon(
                      _sembunyikan
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.pudar,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _sembunyikan = !_sembunyikan),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
