import 'package:flutter/material.dart';

import '../../../models/filter_wisata.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../widgets/chip_pilihan.dart';
import '../../../widgets/tombol_utama.dart';
import '../../../utils/bahasa.dart';

/// Lembar "Filter & Urutkan" yang muncul dari bawah layar.
///
/// Pengguna memilih lokasi (provinsi) dan cara mengurutkan, lalu menekan
/// "Terapkan". Hasilnya dikembalikan ke halaman Jelajah lewat Navigator.pop.
/// Menekan "Atur Ulang" mengosongkan lokasi, label, dan urutan.
class LembarFilter extends StatefulWidget {
  const LembarFilter({
    super.key,
    required this.filterAwal,
    required this.daftarLokasi,
  });

  final FilterWisata filterAwal;
  final List<String> daftarLokasi;

  /// Menampilkan lembar dan menunggu pilihan pengguna.
  /// Hasil null = pengguna menutup lembar tanpa menerapkan.
  static Future<FilterWisata?> tampilkan(
    BuildContext context, {
    required FilterWisata filterAwal,
    required List<String> daftarLokasi,
  }) {
    return showModalBottomSheet<FilterWisata>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.putih,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          LembarFilter(filterAwal: filterAwal, daftarLokasi: daftarLokasi),
    );
  }

  @override
  State<LembarFilter> createState() => _LembarFilterState();
}

class _LembarFilterState extends State<LembarFilter> {
  late String? _lokasi = widget.filterAwal.lokasi;
  late UrutanWisata _urutan = widget.filterAwal.urutan;

  void _terapkan() {
    Navigator.pop(
      context,
      widget.filterAwal.copyWith(
        lokasi: _lokasi,
        hapusLokasi: _lokasi == null,
        urutan: _urutan,
      ),
    );
  }

  void _aturUlang() {
    Navigator.pop(
      context,
      widget.filterAwal.copyWith(
        hapusLokasi: true,
        hapusLabel: true,
        urutan: UrutanWisata.populer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        // Paling tinggi 80% layar; isinya bisa digulir.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Filter & Urutkan', 'Filter & Sort'),
                style: AppTeks.judulBagian,
              ),
              const SizedBox(height: 18),

              Text(tr('Lokasi', 'Location'), style: AppTeks.subjudul),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChipPilihan(
                    label: tr('Semua Lokasi', 'All Locations'),
                    kecil: true,
                    dipilih: _lokasi == null,
                    onTap: () => setState(() => _lokasi = null),
                  ),
                  for (final l in widget.daftarLokasi)
                    ChipPilihan(
                      label: l,
                      kecil: true,
                      dipilih: _lokasi == l,
                      onTap: () => setState(() => _lokasi = l),
                    ),
                ],
              ),
              const SizedBox(height: 22),

              Text(tr('Urutkan', 'Sort'), style: AppTeks.subjudul),
              const SizedBox(height: 4),
              RadioGroup<UrutanWisata>(
                groupValue: _urutan,
                onChanged: (u) {
                  if (u != null) setState(() => _urutan = u);
                },
                child: Column(
                  children: [
                    for (final u in UrutanWisata.values)
                      RadioListTile<UrutanWisata>(
                        value: u,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        activeColor: AppColors.primer,
                        title: Text(
                          u.labelTampil,
                          style: AppTeks.jakarta(14.5, warna: AppColors.navy),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TombolUtama(
                      label: tr('Atur Ulang', 'Reset'),
                      gaya: GayaTombol.garis,
                      onPressed: _aturUlang,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TombolUtama(
                      label: tr('Terapkan', 'Apply'),
                      onPressed: _terapkan,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
