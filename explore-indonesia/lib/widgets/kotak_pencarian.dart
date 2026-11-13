import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';
import '../utils/bahasa.dart';

/// Kotak pencarian putih dengan ikon kaca pembesar dan tombol filter biru
/// (design/home.png & destinasi.png).
///
/// - Kalau ada tulisan, muncul tombol × untuk menghapus kata kunci.
/// - [onFilter] null = tombol filter tidak ditampilkan.
/// - [jumlahFilter] > 0 = angka kecil di tombol filter (filter aktif).
class KotakPencarian extends StatefulWidget {
  const KotakPencarian({
    super.key,
    this.hint,
    this.controller,
    this.fokusOtomatis = false,
    this.onChanged,
    this.onSubmitted,
    this.onHapus,
    this.onFilter,
    this.jumlahFilter = 0,
  });

  /// Kosong = petunjuk bawaan (mengikuti bahasa).
  final String? hint;
  final TextEditingController? controller;
  final bool fokusOtomatis;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Dipanggil setelah tombol × menghapus kata kunci.
  final VoidCallback? onHapus;
  final VoidCallback? onFilter;
  final int jumlahFilter;

  @override
  State<KotakPencarian> createState() => _KotakPencarianState();
}

class _KotakPencarianState extends State<KotakPencarian> {
  // Kalau halaman tidak memberi controller, buat sendiri.
  late final TextEditingController _isian =
      widget.controller ?? TextEditingController();

  @override
  void initState() {
    super.initState();
    // Gambar ulang saat isi berubah, supaya tombol × muncul/hilang.
    _isian.addListener(_perbarui);
  }

  @override
  void dispose() {
    _isian.removeListener(_perbarui);
    if (widget.controller == null) _isian.dispose();
    super.dispose();
  }

  void _perbarui() => setState(() {});

  void _hapus() {
    _isian.clear();
    widget.onChanged?.call('');
    widget.onHapus?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: AppColors.primer),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _isian,
              autofocus: widget.fokusOtomatis,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              textInputAction: TextInputAction.search,
              style: AppTeks.jakarta(15, warna: AppColors.navy),
              // Kotak ini punya bingkai sendiri, jadi garis bawaan tema dimatikan.
              decoration: InputDecoration(
                hintText:
                    widget.hint ??
                    tr(
                      'Cari destinasi impianmu',
                      'Search your dream destination',
                    ),
                hintStyle: AppTeks.jakarta(15, warna: AppColors.pudar),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_isian.text.isNotEmpty)
            IconButton(
              tooltip: tr('Hapus pencarian', 'Clear search'),
              onPressed: _hapus,
              icon: const Icon(Icons.close_rounded, color: AppColors.pudar),
            ),
          if (widget.onFilter != null)
            Material(
              color: AppColors.primer,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: widget.onFilter,
                child: Tooltip(
                  message: tr('Filter & urutkan', 'Filter & sort'),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Badge(
                      isLabelVisible: widget.jumlahFilter > 0,
                      label: Text('${widget.jumlahFilter}'),
                      backgroundColor: AppColors.aksen,
                      child: const Icon(
                        Icons.tune_rounded,
                        color: AppColors.putih,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
