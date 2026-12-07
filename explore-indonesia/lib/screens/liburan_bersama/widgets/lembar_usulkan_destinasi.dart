import 'package:flutter/material.dart';

import '../../../data/api_client.dart';
import '../../../data/liburan_bersama_repository.dart';
import '../../../data/wisata_repository.dart';
import '../../../models/liburan_bersama.dart';
import '../../../models/wisata.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';
import '../../../widgets/gambar_wisata.dart';
import '../../../widgets/pesan_singkat.dart';
import '../../../widgets/tombol_utama.dart';

/// Membuka lembar bawah "Usulkan Destinasi".
/// Hasil: usulan baru, atau null kalau lembar ditutup tanpa mengusulkan.
///
/// Isi lembar:
/// 1. Kotak cari + daftar destinasi (yang sudah diusulkan diberi tanda).
/// 2. Setelah destinasi dipilih: catatan singkat (opsional) + "Usulkan".
Future<UsulanDestinasi?> bukaLembarUsulkanDestinasi(
  BuildContext context, {
  required int rencanaId,
  required Set<int> sudahDiusulkan,
}) => showModalBottomSheet<UsulanDestinasi>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColors.putih,
  showDragHandle: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => _LembarUsulkan(
    rencanaId: rencanaId,
    sudahDiusulkan: sudahDiusulkan,
  ),
);

class _LembarUsulkan extends StatefulWidget {
  const _LembarUsulkan({required this.rencanaId, required this.sudahDiusulkan});

  final int rencanaId;
  final Set<int> sudahDiusulkan;

  @override
  State<_LembarUsulkan> createState() => _LembarUsulkanState();
}

class _LembarUsulkanState extends State<_LembarUsulkan> {
  final _cari = TextEditingController();
  final _catatan = TextEditingController();
  late final Future<List<Wisata>> _semua = WisataRepository().ambilSemua();
  Wisata? _dipilih;
  bool _mengirim = false;

  @override
  void dispose() {
    _cari.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final w = _dipilih;
    if (w == null) return;
    setState(() => _mengirim = true);
    try {
      final baru = await LiburanBersamaRepository.instance.usulkan(
        widget.rencanaId,
        destinasiId: w.id,
        catatan: _catatan.text,
      );
      if (mounted) Navigator.pop(context, baru);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lembar setinggi 85% layar, dan ikut naik saat keyboard muncul.
    final tinggi = MediaQuery.sizeOf(context).height * 0.85;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: tinggi,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: _dipilih == null ? _pilihDestinasi() : _isiCatatan(_dipilih!),
        ),
      ),
    );
  }

  /// Tahap 1: pilih destinasi dari daftar.
  Widget _pilihDestinasi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr('Usulkan Destinasi', 'Propose a Place'),
          style: AppTeks.judulBagian,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cari,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: tr('Cari destinasi...', 'Search places...'),
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: FutureBuilder<List<Wisata>>(
            future: _semua,
            builder: (context, hasil) {
              if (hasil.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (hasil.hasError) {
                final e = hasil.error;
                return Center(
                  child: Text(
                    e is ApiException
                        ? e.pesan
                        : tr(
                            'Daftar destinasi gagal dimuat.',
                            'Places could not be loaded.',
                          ),
                    textAlign: TextAlign.center,
                    style: AppTeks.jakarta(14, warna: AppColors.pudar),
                  ),
                );
              }
              final kata = _cari.text.trim().toLowerCase();
              final daftar = [
                for (final w in hasil.data ?? const <Wisata>[])
                  if (kata.isEmpty ||
                      w.nama.toLowerCase().contains(kata) ||
                      w.lokasi.toLowerCase().contains(kata))
                    w,
              ];
              if (daftar.isEmpty) {
                return Center(
                  child: Text(
                    tr('Destinasi tidak ditemukan.', 'No places found.'),
                    style: AppTeks.jakarta(14, warna: AppColors.pudar),
                  ),
                );
              }
              return ListView.separated(
                itemCount: daftar.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final w = daftar[i];
                  final sudah = widget.sudahDiusulkan.contains(w.id);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    enabled: !sudah,
                    onTap: sudah ? null : () => setState(() => _dipilih = w),
                    leading: GambarWisata(
                      url: w.fotoUtama,
                      width: 52,
                      height: 52,
                      radius: 12,
                    ),
                    title: Text(
                      w.nama,
                      style: AppTeks.jakarta(
                        14.5,
                        tebal: FontWeight.w600,
                        warna: sudah ? AppColors.pudar : AppColors.navy,
                      ),
                    ),
                    subtitle: Text(
                      sudah
                          ? tr('Sudah diusulkan', 'Already proposed')
                          : '${w.lokasi} • ${Format.rupiah(w.hargaMulai)}',
                      style: AppTeks.inter(12, warna: AppColors.pudar),
                    ),
                    trailing: sudah
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.sukses,
                          )
                        : const Icon(Icons.chevron_right),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// Tahap 2: catatan singkat (opsional), lalu kirim.
  Widget _isiCatatan(Wisata w) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: tr('Pilih destinasi lain', 'Choose another place'),
              onPressed: _mengirim ? null : () => setState(() => _dipilih = null),
              icon: const Icon(Icons.arrow_back),
            ),
            Expanded(
              child: Text(
                tr('Usulkan Destinasi', 'Propose a Place'),
                style: AppTeks.judulBagian,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primerMuda,
            borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
          ),
          child: Row(
            children: [
              GambarWisata(url: w.fotoUtama, width: 56, height: 56, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      w.nama,
                      style: AppTeks.jakarta(
                        15,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    Text(
                      '${w.lokasi} • ${Format.rupiah(w.hargaMulai)}',
                      style: AppTeks.inter(12, warna: AppColors.teks),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _catatan,
          enabled: !_mengirim,
          maxLength: 200,
          maxLines: 3,
          minLines: 2,
          decoration: InputDecoration(
            labelText: tr('Alasan singkat (opsional)', 'Short reason (optional)'),
            hintText: tr(
              'Contoh: Pemandangannya bagus untuk foto bareng',
              'Example: Great views for group photos',
            ),
          ),
        ),
        const Spacer(),
        TombolUtama(
          label: tr('Usulkan', 'Propose'),
          ikon: Icons.send_rounded,
          sedangMemuat: _mengirim,
          onPressed: _kirim,
        ),
      ],
    );
  }
}
