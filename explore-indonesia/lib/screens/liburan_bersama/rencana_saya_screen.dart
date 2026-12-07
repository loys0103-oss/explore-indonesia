import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/liburan_bersama_repository.dart';
import '../../models/liburan_bersama.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/tombol_utama.dart';
import 'widgets/bantu_rencana.dart';

/// Daftar "Rencana Liburan Bersama" yang saya ikuti.
/// Dibuka dari menu Profil.
///
/// - "Buat Rencana"   -> halaman Buat Rencana
/// - "Gabung"         -> halaman Gabung (ketik kode undangan)
/// - Kartu ditekan    -> Detail Rencana
/// Daftar dimuat ulang otomatis setiap kali LiburanBersamaRepository berubah
/// (grup baru dibuat, diikuti, dihapus, atau ditinggalkan).
class RencanaSayaScreen extends StatefulWidget {
  const RencanaSayaScreen({super.key});

  @override
  State<RencanaSayaScreen> createState() => _RencanaSayaScreenState();
}

class _RencanaSayaScreenState extends State<RencanaSayaScreen> {
  final _repo = LiburanBersamaRepository.instance;
  List<Rencana> _daftar = [];
  bool _memuat = true;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_muat);
    _muat();
  }

  @override
  void dispose() {
    _repo.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final hasil = await _repo.ambilDaftar();
      if (!mounted) return;
      setState(() {
        _daftar = hasil;
        _galat = null;
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.pesan;
        _memuat = false;
      });
    }
  }

  void _buat() => Navigator.pushNamed(context, Rute.buatLiburanBersama);
  void _gabung() => Navigator.pushNamed(context, Rute.gabungLiburanBersama);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Rencana Liburan Bersama', 'Group Trip Plans')),
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_memuat) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _daftar.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.cloud_off_rounded,
        judul: tr('Rencana gagal dimuat', 'Plans could not be loaded'),
        pesan: _galat!,
        labelTombol: tr('Coba Lagi', 'Try Again'),
        onTombol: () {
          setState(() => _memuat = true);
          _muat();
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          8,
          AppUkuran.tepiHalaman,
          28,
        ),
        children: [
          const _KotakPenjelasan(),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TombolUtama(
                  label: tr('Buat Rencana', 'New Plan'),
                  ikon: Icons.add_rounded,
                  onPressed: _buat,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TombolUtama(
                  label: tr('Gabung', 'Join'),
                  ikon: Icons.group_add_outlined,
                  gaya: GayaTombol.garis,
                  onPressed: _gabung,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_daftar.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(
                children: [
                  const Icon(
                    Icons.luggage_outlined,
                    size: 48,
                    color: AppColors.pudar,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Belum ada rencana', 'No plans yet'),
                    style: AppTeks.judulBagian,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Buat rencana baru, lalu bagikan tautan undangannya ke teman atau keluarga.',
                      'Create a new plan, then share the invite link with friends or family.',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTeks.jakarta(14, warna: AppColors.pudar),
                  ),
                ],
              ),
            )
          else ...[
            Text(
              tr('Rencana Saya', 'My Plans'),
              style: AppTeks.judulBagian,
            ),
            const SizedBox(height: 10),
            for (final r in _daftar) ...[
              _KartuRencana(
                rencana: r,
                onTap: () => Navigator.pushNamed(
                  context,
                  Rute.detailLiburanBersama,
                  arguments: r.id,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

/// Kotak biru muda yang menjelaskan fitur ini dalam satu kalimat.
class _KotakPenjelasan extends StatelessWidget {
  const _KotakPenjelasan();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.primer,
            child: Icon(Icons.groups_2_outlined, color: AppColors.putih),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(
                'Susun perjalanan bersama dalam satu grup: pilih destinasi lewat voting dan catat biaya bersama.',
                'Plan a trip together in one group: vote on destinations and track shared costs.',
              ),
              style: AppTeks.inter(12.5, warna: AppColors.teks),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuRencana extends StatelessWidget {
  const _KartuRencana({required this.rencana, required this.onTap});

  final Rencana rencana;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = rencana;
    return Material(
      color: AppColors.putih,
      borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
            border: Border.all(color: AppColors.garis),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primerLembut,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.luggage_outlined, color: AppColors.primer),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTeks.jakarta(
                        16,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      teksTanggalRencana(r.tanggalMulai, r.tanggalSelesai),
                      style: AppTeks.inter(12.5, warna: AppColors.teks),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.people_alt_outlined,
                          size: 15,
                          color: AppColors.pudar,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          teksJumlahAnggota(r.jumlahAnggota),
                          style: AppTeks.inter(12, warna: AppColors.pudar),
                        ),
                        if (r.sayaPembuat) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primerMuda,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tr('Pembuat', 'Owner'),
                              style: AppTeks.inter(
                                11,
                                tebal: FontWeight.w700,
                                warna: AppColors.primer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.teks),
            ],
          ),
        ),
      ),
    );
  }
}
