import 'package:flutter/material.dart';

import '../../../data/rencana_repository.dart';
import '../../../models/rencana_perjalanan.dart';
import '../../../models/wisata.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';
import '../../../widgets/tombol_utama.dart';
import 'lembar_form_rencana.dart';

/// Lembar "Tambah ke Rencana" yang dibuka dari halaman Detail Wisata.
///
/// Langkahnya:
///   1. pilih rencana (atau buat rencana baru),
///   2. pilih hari kunjungan,
///   3. tekan "Tambahkan".
///
/// Hasilnya rencana tujuan, atau null kalau dibatalkan.
class LembarTambahKeRencana extends StatefulWidget {
  const LembarTambahKeRencana({
    super.key,
    required this.wisata,
    required this.hargaTiket,
  });

  final Wisata wisata;

  /// Harga tiket per orang, sama dengan yang tampil di halaman detail.
  final int hargaTiket;

  static Future<RencanaPerjalanan?> buka(
    BuildContext context, {
    required Wisata wisata,
    required int hargaTiket,
  }) => showModalBottomSheet<RencanaPerjalanan>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.putih,
    builder: (_) =>
        LembarTambahKeRencana(wisata: wisata, hargaTiket: hargaTiket),
  );

  @override
  State<LembarTambahKeRencana> createState() => _LembarTambahKeRencanaState();
}

class _LembarTambahKeRencanaState extends State<LembarTambahKeRencana> {
  final _repo = RencanaRepository.instance;
  int? _rencanaId;
  int _hari = 1;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    // Rencana pertama langsung terpilih supaya pengguna tinggal menekan.
    final semua = _repo.semua;
    if (semua.isNotEmpty) _rencanaId = semua.first.id;
  }

  Future<void> _buatBaru() async {
    final baru = await LembarFormRencana.buka(context);
    if (baru != null && mounted) {
      setState(() {
        _rencanaId = baru.id;
        _hari = 1;
      });
    }
  }

  Future<void> _tambahkan(RencanaPerjalanan r) async {
    setState(() => _menyimpan = true);
    final w = widget.wisata;
    await _repo.tambahKunjungan(
      rencanaId: r.id,
      hari: _hari,
      wisataId: w.id,
      namaWisata: w.nama,
      lokasi: w.lokasi,
      fotoUtama: w.fotoUtama,
      hargaTiket: widget.hargaTiket,
    );
    if (mounted) Navigator.pop(context, _repo.ambil(r.id));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final semua = _repo.semua;
        final terpilih = _rencanaId == null ? null : _repo.ambil(_rencanaId!);
        if (terpilih != null && _hari > terpilih.jumlahHari) {
          _hari = terpilih.jumlahHari;
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr('Tambah ke Rencana', 'Add to Plan'),
                style: AppTeks.judulBagian,
              ),
              const SizedBox(height: 4),
              Text(widget.wisata.nama, style: AppTeks.isi),
              const SizedBox(height: 16),

              // ---- 1. Pilih rencana ----
              Text(
                tr('Pilih rencana', 'Choose a plan'),
                style: AppTeks.subjudul,
              ),
              const SizedBox(height: 8),
              if (semua.isEmpty)
                Text(
                  tr(
                    'Kamu belum punya rencana perjalanan. Buat dulu, misalnya "Liburan Yogyakarta 3 hari".',
                    'You have no trip plans yet. Create one first, e.g. "Yogyakarta holiday, 3 days".',
                  ),
                  style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
                ),
              for (final r in semua)
                _PilihanRencana(
                  rencana: r,
                  terpilih: r.id == _rencanaId,
                  sudahAda: r.berisiWisata(widget.wisata.id),
                  onTap: () => setState(() {
                    _rencanaId = r.id;
                    _hari = 1;
                  }),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('buat-rencana-dari-detail'),
                  onPressed: _buatBaru,
                  icon: const Icon(Icons.add),
                  label: Text(tr('Buat Rencana Baru', 'Create New Plan')),
                ),
              ),

              // ---- 2. Pilih hari ----
              if (terpilih != null) ...[
                const SizedBox(height: 8),
                Text(
                  tr('Hari kunjungan', 'Visit day'),
                  style: AppTeks.subjudul,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var h = 1; h <= terpilih.jumlahHari; h++)
                      ChoiceChip(
                        key: ValueKey('pilih-hari-$h'),
                        label: Text(
                          '${tr('Hari', 'Day')} $h • ${Format.tanggalPendek(terpilih.tanggalHari(h))}',
                        ),
                        selected: _hari == h,
                        onSelected: (_) => setState(() => _hari = h),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                TombolUtama(
                  key: const ValueKey('konfirmasi-tambah-rencana'),
                  label: tr('Tambahkan', 'Add'),
                  ikon: Icons.event_available_outlined,
                  sedangMemuat: _menyimpan,
                  onPressed: _menyimpan ? null : () => _tambahkan(terpilih),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PilihanRencana extends StatelessWidget {
  const _PilihanRencana({
    required this.rencana,
    required this.terpilih,
    required this.sudahAda,
    required this.onTap,
  });

  final RencanaPerjalanan rencana;
  final bool terpilih;
  final bool sudahAda;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = rencana;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: terpilih ? AppColors.primerMuda : AppColors.putih,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: terpilih ? AppColors.primer : AppColors.garis,
          ),
        ),
        child: ListTile(
          key: ValueKey('pilih-rencana-${r.id}'),
          onTap: onTap,
          selected: terpilih,
          leading: Icon(
            terpilih ? Icons.radio_button_checked : Icons.radio_button_off,
            color: terpilih ? AppColors.primer : AppColors.pudar,
          ),
          title: Text(r.judul, style: AppTeks.subjudul),
          subtitle: Text(
            [
              '${Format.tanggalPendek(r.tanggalMulai)} • ${tr('${r.jumlahHari} hari', '${r.jumlahHari} days')}',
              if (sudahAda)
                tr(
                  'Destinasi ini sudah ada di rencana',
                  'Already in this plan',
                ),
            ].join('\n'),
            style: AppTeks.kecil,
          ),
        ),
      ),
    );
  }
}
