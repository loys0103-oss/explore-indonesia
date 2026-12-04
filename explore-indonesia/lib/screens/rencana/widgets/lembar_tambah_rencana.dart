import 'package:flutter/material.dart';

import '../../../data/auth_repository.dart';
import '../../../data/rencana_repository.dart';
import '../../../models/rencana_perjalanan.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';
import '../../../widgets/pesan_singkat.dart';

/// Membuka lembar dari bawah layar untuk memasukkan [item] ke sebuah
/// rencana perjalanan: pilih rencana yang sudah ada, atau buat yang baru.
///
/// Dipakai oleh tombol "Tambah ke Rencana" di halaman Detail Wisata.
Future<void> tampilkanLembarTambahRencana(
  BuildContext context,
  ItemRencana item,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true, // supaya lembar naik saat keyboard muncul
    backgroundColor: AppColors.putih,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LembarTambahRencana(item: item),
  );
}

class _LembarTambahRencana extends StatefulWidget {
  const _LembarTambahRencana({required this.item});
  final ItemRencana item;

  @override
  State<_LembarTambahRencana> createState() => _LembarTambahRencanaState();
}

class _LembarTambahRencanaState extends State<_LembarTambahRencana> {
  final _judul = TextEditingController();
  bool _sibuk = false;

  @override
  void dispose() {
    _judul.dispose();
    super.dispose();
  }

  /// Masukkan destinasi ke rencana [rencana], lalu tutup lembar.
  Future<void> _masukkan(RencanaPerjalanan rencana) async {
    final repo = RencanaRepository.instance;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _sibuk = true);
    try {
      final berhasil = await repo.tambahDestinasi(rencana.id, widget.item);
      navigator.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.navy,
            duration: const Duration(seconds: 2),
            content: Text(
              berhasil
                  ? tr(
                      '${widget.item.nama} ditambahkan ke "${rencana.judul}"',
                      '${widget.item.nama} added to "${rencana.judul}"',
                    )
                  : tr(
                      '${widget.item.nama} sudah ada di "${rencana.judul}"',
                      '${widget.item.nama} is already in "${rencana.judul}"',
                    ),
            ),
          ),
        );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _sibuk = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  /// Buat rencana baru dari isian judul, lalu langsung masukkan destinasi.
  Future<void> _buatBaru() async {
    final judul = _judul.text.trim();
    if (judul.isEmpty) {
      tampilkanPesan(
        context,
        tr('Tulis nama rencana dulu.', 'Please enter a plan name.'),
        gagal: true,
      );
      return;
    }
    setState(() => _sibuk = true);
    try {
      final rencana = await RencanaRepository.instance.buat(judul);
      await _masukkan(rencana);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _sibuk = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final daftar = RencanaRepository.instance.daftar;
    final bawah = MediaQuery.viewInsetsOf(context).bottom; // tinggi keyboard

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bawah),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.garis,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                tr('Tambah ke Rencana', 'Add to Plan'),
                style: AppTeks.judulBagian,
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'Pilih rencana untuk ${widget.item.nama}.',
                  'Choose a plan for ${widget.item.nama}.',
                ),
                style: AppTeks.isi,
              ),
              const SizedBox(height: 12),

              // ---- Rencana yang sudah ada ----
              for (final r in daftar)
                ListTile(
                  key: ValueKey('pilih-rencana-${r.id}'),
                  enabled: !_sibuk,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.luggage_outlined,
                    color: AppColors.primer,
                  ),
                  title: Text(r.judul, style: AppTeks.judulKartu),
                  subtitle: Text(
                    tr(
                      '${r.item.length} destinasi',
                      '${r.item.length} destinations',
                    ),
                    style: AppTeks.kecil,
                  ),
                  trailing: r.berisi(widget.item.wisataId)
                      ? const Icon(Icons.check_circle, color: AppColors.sukses)
                      : const Icon(Icons.add_circle_outline),
                  onTap: () => _masukkan(r),
                ),
              if (daftar.isNotEmpty) const Divider(height: 24),

              // ---- Buat rencana baru ----
              Text(
                tr('Buat rencana baru', 'Create a new plan'),
                style: AppTeks.judulKartu,
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('isian-judul-rencana'),
                controller: _judul,
                enabled: !_sibuk,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _buatBaru(),
                decoration: InputDecoration(
                  hintText: tr(
                    'Misal: Liburan Yogyakarta 3 hari',
                    'e.g. 3-day Yogyakarta holiday',
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('tombol-buat-rencana'),
                onPressed: _sibuk ? null : _buatBaru,
                icon: const Icon(Icons.add),
                label: Text(tr('Buat & Tambahkan', 'Create & Add')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
