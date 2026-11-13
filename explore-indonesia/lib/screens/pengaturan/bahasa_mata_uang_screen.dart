import 'package:flutter/material.dart';

import '../../data/preferensi_repository.dart';
import '../../models/preferensi.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';

/// Halaman Bahasa & Mata Uang (design/Bahasa & Mata Uang - Eksplore Indonesia.png).
///
/// Pilihan baru disimpan (di browser) saat "Simpan Perubahan" ditekan.
/// Mata uang hanya mengubah TAMPILAN harga wisata; pembayaran & riwayat
/// transaksi tetap dalam Rupiah.
class BahasaMataUangScreen extends StatefulWidget {
  const BahasaMataUangScreen({super.key});

  @override
  State<BahasaMataUangScreen> createState() => _BahasaMataUangScreenState();
}

class _BahasaMataUangScreenState extends State<BahasaMataUangScreen> {
  final _pref = PreferensiRepository.instance;
  late Bahasa _bahasa = _pref.bahasa;
  late MataUang _mataUang = _pref.mataUang;
  bool _memuat = false;

  bool get _berubah => _bahasa != _pref.bahasa || _mataUang != _pref.mataUang;

  Future<void> _simpan() async {
    setState(() => _memuat = true);
    await _pref.simpan(bahasa: _bahasa, mataUang: _mataUang);
    if (!mounted) return;
    tampilkanPesan(context, tr('Preferensi tersimpan', 'Preferences saved'));
    Navigator.pop(context);
  }

  /// Contoh harga 350.000 dalam mata uang [m] (tanpa mengubah preferensi).
  static String _contoh(MataUang m) => m == MataUang.idr
      ? Format.rupiah(350000)
      : '≈ US\$${(350000 / PreferensiRepository.rupiahPerUsd).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Bahasa & Mata Uang', 'Language & Currency')),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TombolUtama(
            label: tr('Simpan Perubahan', 'Save Changes'),
            ikon: Icons.check_rounded,
            sedangMemuat: _memuat,
            onPressed: _berubah ? _simpan : null,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          24,
        ),
        children: [
          _Judul(
            judul: tr('Bahasa Aplikasi', 'App Language'),
            label: tr('Tampilan', 'Display'),
            keterangan: tr(
              'Pilih bahasa tampilan aplikasi.',
              'Choose the app display language.',
            ),
          ),
          for (final b in Bahasa.values)
            _Pilihan(
              singkatan: b.singkatan,
              judul: b.nama,
              keterangan: b.keteranganTampil,
              dipilih: _bahasa == b,
              onTap: () => setState(() => _bahasa = b),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2),
            child: Text(
              tr(
                'Teks aplikasi tersedia dalam English. Isi data dari server '
                    '(deskripsi wisata, ulasan, kuliner) tetap dalam Bahasa '
                    'Indonesia sampai API Laravel menyediakan terjemahannya.',
                'App text is available in English. Server content '
                    '(attraction descriptions, reviews, food) stays in '
                    'Indonesian until the Laravel API provides translations.',
              ),
              style: AppTeks.inter(12, warna: AppColors.pudar),
            ),
          ),
          const SizedBox(height: 24),
          _Judul(
            judul: tr('Mata Uang Harga', 'Price Currency'),
            label: tr('Estimasi', 'Estimate'),
            keterangan: tr(
              'Pilih mata uang untuk perkiraan harga tiket wisata.',
              'Choose a currency for estimated ticket prices.',
            ),
          ),
          for (final m in MataUang.values)
            _Pilihan(
              singkatan: m.simbol,
              judul: m.namaTampil,
              keterangan: '${tr('Contoh', 'Example')}: ${_contoh(m)}',
              dipilih: _mataUang == m,
              onTap: () => setState(() => _mataUang = m),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primerMuda,
              borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: AppColors.primer),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Ketentuan Pembayaran', 'Payment Terms'),
                        style: AppTeks.jakarta(
                          14,
                          tebal: FontWeight.w700,
                          warna: AppColors.primer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'Pembayaran tetap diproses dalam Rupiah. USD hanya '
                              'perkiraan harga wisata dengan kurs tetap '
                              'Rp ${Format.angka(PreferensiRepository.rupiahPerUsd)} '
                              '= US\$1. Total pesanan dan riwayat transaksi '
                              'tidak berubah.',
                          'Payments are always processed in Rupiah. USD is '
                              'only an estimate for attraction prices at a '
                              'fixed rate of Rp '
                              '${Format.angka(PreferensiRepository.rupiahPerUsd)} '
                              '= US\$1. Order totals and transaction history '
                              'do not change.',
                        ),
                        style: AppTeks.inter(12.5, warna: AppColors.navy),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul({
    required this.judul,
    required this.label,
    required this.keterangan,
  });
  final String judul;
  final String label;
  final String keterangan;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(judul, style: AppTeks.judulBagian)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primerMuda,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  style: AppTeks.inter(
                    11,
                    tebal: FontWeight.w600,
                    warna: AppColors.primer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(keterangan, style: AppTeks.jakarta(13, warna: AppColors.teks)),
        ],
      ),
    );
  }
}

/// Kartu pilihan bergaya radio (dipilih = garis biru + centang).
class _Pilihan extends StatelessWidget {
  const _Pilihan({
    required this.singkatan,
    required this.judul,
    required this.keterangan,
    required this.dipilih,
    required this.onTap,
  });

  final String singkatan;
  final String judul;
  final String keterangan;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: dipilih,
        button: true,
        child: Material(
          color: dipilih ? AppColors.primerMuda : AppColors.putih,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
            side: BorderSide(
              color: dipilih ? AppColors.primer : AppColors.garis,
              width: dipilih ? 1.6 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dipilih
                          ? AppColors.primerLembut
                          : AppColors.latarLembut,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      singkatan,
                      style: AppTeks.jakarta(
                        15,
                        tebal: FontWeight.w700,
                        warna: dipilih ? AppColors.primer : AppColors.teks,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          judul,
                          style: AppTeks.jakarta(
                            15,
                            tebal: FontWeight.w700,
                            warna: AppColors.navy,
                          ),
                        ),
                        Text(
                          keterangan,
                          style: AppTeks.inter(
                            12,
                            warna: dipilih ? AppColors.primer : AppColors.teks,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    dipilih
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: dipilih ? AppColors.primer : AppColors.garis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
