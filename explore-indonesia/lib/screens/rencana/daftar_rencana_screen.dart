import 'package:flutter/material.dart';

import '../../data/rencana_repository.dart';
import '../../models/rencana_perjalanan.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/keadaan_kosong.dart';
import 'widgets/lembar_form_rencana.dart';

/// Daftar semua Rencana Perjalanan pengguna (dibuka dari menu Profil).
class DaftarRencanaScreen extends StatelessWidget {
  const DaftarRencanaScreen({super.key});

  Future<void> _buat(BuildContext context) async {
    final baru = await LembarFormRencana.buka(context);
    if (baru != null && context.mounted) {
      Navigator.pushNamed(context, Rute.detailRencana, arguments: baru.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = RencanaRepository.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Rencana Perjalanan', 'Trip Plans')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('tombol-buat-rencana'),
        onPressed: () => _buat(context),
        icon: const Icon(Icons.add),
        label: Text(tr('Buat Rencana', 'Create Plan')),
      ),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final semua = repo.semua;
          if (semua.isEmpty) {
            return KeadaanKosong(
              ikon: Icons.map_outlined,
              judul: tr('Belum ada rencana', 'No plans yet'),
              pesan: tr(
                'Susun destinasi favoritmu menjadi jadwal harian lengkap dengan perkiraan biaya. Contoh: "Liburan Yogyakarta 3 hari, anggaran Rp1 juta per orang".',
                'Turn your favorite places into a daily schedule with estimated costs. Example: "Yogyakarta holiday, 3 days, Rp1 million budget per person".',
              ),
              labelTombol: tr('Buat Rencana', 'Create Plan'),
              onTombol: () => _buat(context),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppUkuran.tepiHalaman,
              8,
              AppUkuran.tepiHalaman,
              96, // ruang untuk tombol "Buat Rencana"
            ),
            itemCount: semua.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _KartuRencana(rencana: semua[i]),
          );
        },
      ),
    );
  }
}

class _KartuRencana extends StatelessWidget {
  const _KartuRencana({required this.rencana});

  final RencanaPerjalanan rencana;

  @override
  Widget build(BuildContext context) {
    final r = rencana;
    final b = r.biaya;
    final jumlahTempat = r.kunjungan.length;
    return Material(
      color: AppColors.putih,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.garis),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('rencana-${r.id}'),
        onTap: () =>
            Navigator.pushNamed(context, Rute.detailRencana, arguments: r.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(r.judul, style: AppTeks.judulKartu)),
                  const Icon(Icons.chevron_right, color: AppColors.teks),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${Format.tanggalPendek(r.tanggalMulai)} • ${tr('${r.jumlahHari} hari', '${r.jumlahHari} days')} • ${tr('${r.jumlahOrang} orang', '${r.jumlahOrang} people')} • ${tr('$jumlahTempat destinasi', '$jumlahTempat places')}',
                style: AppTeks.kecil,
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Perkiraan per orang', 'Estimate per person'),
                          style: AppTeks.kecil,
                        ),
                        Text(
                          Format.rupiah(b.totalPerOrang),
                          style: AppTeks.harga,
                        ),
                      ],
                    ),
                  ),
                  if (b.adaAnggaran)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: b.melebihiAnggaran
                            ? AppColors.bahayaMuda
                            : AppColors.suksesMuda,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        b.melebihiAnggaran
                            ? tr('Melebihi anggaran', 'Over budget')
                            : tr('Sesuai anggaran', 'Within budget'),
                        style: AppTeks.inter(
                          11.5,
                          tebal: FontWeight.w700,
                          warna: b.melebihiAnggaran
                              ? AppColors.bahaya
                              : AppColors.sukses,
                        ),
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
