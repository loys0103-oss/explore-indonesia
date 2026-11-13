import 'package:flutter/material.dart';

import '../../data/konten_bantuan.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/salin.dart';
import '../../widgets/chip_pilihan.dart';
import '../../widgets/kotak_pencarian.dart';
import '../../utils/bahasa.dart';

/// Halaman Pusat Bantuan (design/Pusat Bantuan - Eksplore Indonesia.png).
///
/// Berisi: pencarian pertanyaan, saringan topik, tanya-jawab yang bisa
/// dibuka-tutup, panduan langkah demi langkah, dan informasi kontak.
class PusatBantuanScreen extends StatefulWidget {
  const PusatBantuanScreen({super.key});

  @override
  State<PusatBantuanScreen> createState() => _PusatBantuanScreenState();
}

class _PusatBantuanScreenState extends State<PusatBantuanScreen> {
  final _cari = TextEditingController();
  String _kataKunci = '';
  String? _topik;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  List<TanyaJawab> get _hasil {
    final kunci = _kataKunci.trim().toLowerCase();
    return KontenBantuan.pertanyaan.where((t) {
      final cocokTopik = _topik == null || t.topik == _topik;
      final cocokKata =
          kunci.isEmpty ||
          t.tanya.toLowerCase().contains(kunci) ||
          t.jawab.toLowerCase().contains(kunci);
      return cocokTopik && cocokKata;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Pusat Bantuan', 'Help Center'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          28,
        ),
        children: [
          Text(
            tr('Halo, ada yang bisa kami bantu?', 'Hi, how can we help?'),
            style: AppTeks.judulHalaman,
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'Temukan jawaban cepat seputar pemesanan, pembayaran, e-tiket, dan pembatalan.',
              'Find quick answers about bookings, payments, e-tickets, and cancellations.',
            ),
            style: AppTeks.jakarta(13.5, warna: AppColors.teks),
          ),
          const SizedBox(height: 14),
          KotakPencarian(
            controller: _cari,
            hint: tr(
              'Cari topik, mis. batal pesanan',
              'Search a topic, e.g. cancel booking',
            ),
            onChanged: (v) => setState(() => _kataKunci = v),
            onHapus: () => setState(() => _kataKunci = ''),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChipPilihan(
                  label: tr('Semua', 'All'),
                  dipilih: _topik == null,
                  onTap: () => setState(() => _topik = null),
                ),
                for (final t in KontenBantuan.topik) ...[
                  const SizedBox(width: 8),
                  ChipPilihan(
                    label: trNama(t),
                    dipilih: _topik == t,
                    onTap: () => setState(() => _topik = t),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),

          Text(
            tr('Pertanyaan Umum', 'Frequently Asked Questions'),
            style: AppTeks.judulBagian,
          ),
          const SizedBox(height: 10),
          if (hasil.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.putih,
                borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
              ),
              child: Column(
                children: [
                  const Icon(Icons.search_off_rounded, color: AppColors.pudar),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Tidak ada pertanyaan yang cocok dengan "$_kataKunci".',
                      'No questions match "$_kataKunci".',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTeks.jakarta(13.5, warna: AppColors.teks),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _cari.clear();
                      _kataKunci = '';
                      _topik = null;
                    }),
                    child: Text(
                      tr('Tampilkan semua pertanyaan', 'Show all questions'),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final t in hasil) ...[
              _KartuLipat(
                judul: t.tanya,
                label: trNama(t.topik),
                isi: Text(
                  t.jawab,
                  style: AppTeks.jakarta(
                    13.5,
                    warna: AppColors.teks,
                    tinggiBaris: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 14),

          Text(tr('Panduan', 'Guides'), style: AppTeks.judulBagian),
          const SizedBox(height: 10),
          for (final p in KontenBantuan.panduan) ...[
            _KartuLipat(
              judul: p.judul,
              ikon: Icons.menu_book_outlined,
              isi: Column(
                children: [
                  for (var i = 0; i < p.langkah.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 11,
                            backgroundColor: AppColors.primerMuda,
                            child: Text(
                              '${i + 1}',
                              style: AppTeks.inter(
                                11,
                                tebal: FontWeight.w700,
                                warna: AppColors.primer,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              p.langkah[i],
                              style: AppTeks.jakarta(
                                13.5,
                                warna: AppColors.teks,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),

          // ---- Kontak ----
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.putih,
              borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
              boxShadow: AppUkuran.bayanganKartu,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.primerMuda,
                      child: Icon(
                        Icons.support_agent_rounded,
                        color: AppColors.primer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr(
                          'Informasi Kontak Bantuan',
                          'Help Contact Information',
                        ),
                        style: AppTeks.jakarta(
                          15,
                          tebal: FontWeight.w700,
                          warna: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.aksenMuda,
                    borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
                  ),
                  child: Text(
                    tr(
                      'CONTOH — kontak resmi belum tersedia. Alamat di bawah adalah alamat contoh dan tidak dapat menerima pesan.',
                      'EXAMPLE — no official contact yet. The address below is an example and cannot receive messages.',
                    ),
                    style: AppTeks.inter(12, warna: AppColors.aksenTua),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.mail_outline,
                      size: 18,
                      color: AppColors.primer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        KontenBantuan.emailContoh,
                        style: AppTeks.jakarta(13.5, warna: AppColors.navy),
                      ),
                    ),
                    TextButton(
                      onPressed: () => salinTeks(
                        context,
                        KontenBantuan.emailContoh,
                        pesan: tr(
                          'Alamat email contoh disalin',
                          'Example email address copied',
                        ),
                      ),
                      child: Text(tr('Salin', 'Copy')),
                    ),
                  ],
                ),
                Text(
                  tr(
                    'Saat menghubungi bantuan, sertakan kode booking (misal EXP-2026-00001) agar pesananmu mudah ditemukan.',
                    'When contacting support, include your booking code (e.g. EXP-2026-00001) so your booking is easy to find.',
                  ),
                  style: AppTeks.inter(12, warna: AppColors.teks),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu yang bisa dibuka-tutup (pertanyaan / panduan).
class _KartuLipat extends StatelessWidget {
  const _KartuLipat({
    required this.judul,
    required this.isi,
    this.label,
    this.ikon,
  });

  final String judul;
  final Widget isi;
  final String? label;
  final IconData? ikon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      clipBehavior: Clip.antiAlias,
      // Material bening: efek sentuh tetap terlihat di atas kartu putih.
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          // Hilangkan garis bawaan ExpansionTile.
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            leading: ikon == null ? null : Icon(ikon, color: AppColors.primer),
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 2,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(
              judul,
              style: AppTeks.jakarta(
                14.5,
                tebal: FontWeight.w700,
                warna: AppColors.navy,
              ),
            ),
            subtitle: label == null
                ? null
                : Text(
                    label!,
                    style: AppTeks.inter(11.5, warna: AppColors.primer),
                  ),
            children: [isi],
          ),
        ),
      ),
    );
  }
}
