import 'package:flutter/material.dart';

import '../../data/konten_legal.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../widgets/kotak_centang.dart';
import '../../widgets/tombol_utama.dart';
import '../../utils/bahasa.dart';

/// Halaman Ketentuan & Privasi (design/Ketentuan & Privasi - Eksplore Indonesia.png).
///
/// - Dua tab: "Ketentuan Penggunaan" dan "Kebijakan Privasi".
/// - Di bawah ada centang persetujuan + tombol "Saya Mengerti".
///   Tombol mengirim nilai `true` ke halaman sebelumnya (Daftar),
///   sehingga centang di halaman Daftar ikut tercentang.
///
/// Perbedaan dari desain (dengan alasan):
/// - Tombol Bagikan & Profil di bilah atas tidak dibuat, karena belum ada
///   fungsinya (aturan: tidak boleh ada tombol pajangan).
/// - Kotak "Terproteksi 256-bit SSL / Sesuai UU PDP" diganti catatan bahwa
///   dokumen masih draf, karena klaim keamanan/hukum itu belum bisa dibuktikan.
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key});

  /// Kirim sebagai arguments untuk membuka halaman ini HANYA UNTUK DIBACA
  /// (dari Profil): bilah centang + "Saya Mengerti" tidak ditampilkan.
  /// Tanpa argumen ini (dari halaman Daftar), persetujuan tetap diminta.
  static const hanyaBaca = 'hanya_baca';

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  int _tab = 0; // 0 = Ketentuan Penggunaan, 1 = Kebijakan Privasi
  bool _setuju = false;

  @override
  Widget build(BuildContext context) {
    final hanyaBaca =
        ModalRoute.of(context)?.settings.arguments == TermsScreen.hanyaBaca;
    final isi = _tab == 0
        ? KontenLegal.syaratKetentuan
        : KontenLegal.kebijakanPrivasi;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ---- Bilah atas ----
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  _TombolKotak(
                    ikon: Icons.arrow_back,
                    tooltip: tr('Kembali', 'Back'),
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      tr('Ketentuan & Privasi', 'Terms & Privacy'),
                      style: AppTeks.jakarta(
                        20,
                        tebal: FontWeight.w800,
                        warna: AppColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ---- Isi yang bisa digulir ----
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const _KartuJudul(),
                  const SizedBox(height: 14),
                  _PilihanTab(
                    aktif: _tab,
                    onPilih: (i) => setState(() => _tab = i),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule,
                        size: 15,
                        color: AppColors.pudar,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          tr(
                            'Diperbarui: ${KontenLegal.diperbarui}',
                            'Updated: ${KontenLegal.diperbarui}',
                          ),
                          style: AppTeks.kecil,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.abuBiru,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          KontenLegal.versi,
                          style: AppTeks.inter(
                            11.5,
                            tebal: FontWeight.w700,
                            warna: AppColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _KotakInfo(
                    ikon: Icons.info_outline,
                    teks: KontenLegal.pengantar,
                  ),
                  const SizedBox(height: 14),
                  _KartuIsi(bagian: isi),
                ],
              ),
            ),

            // ---- Bilah bawah: centang + tombol (hanya saat mendaftar) ----
            if (!hanyaBaca)
              _BilahPersetujuan(
                setuju: _setuju,
                onChanged: (v) => setState(() => _setuju = v),
                onMengerti: () => Navigator.pop(context, true),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tombol ikon persegi biru muda (misal tombol kembali).
class _TombolKotak extends StatelessWidget {
  const _TombolKotak({
    required this.ikon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData ikon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primerLembut,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(ikon, color: AppColors.primer),
          ),
        ),
      ),
    );
  }
}

/// Kartu judul di bagian atas.
class _KartuJudul extends StatelessWidget {
  const _KartuJudul();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.latarLembut,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.putih,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.gavel_rounded, color: AppColors.primer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Ketentuan Layanan', 'Terms of Service'),
                  style: AppTeks.jakarta(
                    15,
                    tebal: FontWeight.w700,
                    warna: AppColors.navy,
                  ),
                ),
                Text(
                  tr(
                    'Panduan penggunaan & perlindungan data',
                    'Usage guide & data protection',
                  ),
                  style: AppTeks.jakarta(12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dua tombol tab berdampingan.
class _PilihanTab extends StatelessWidget {
  const _PilihanTab({required this.aktif, required this.onPilih});
  final int aktif;
  final ValueChanged<int> onPilih;

  @override
  Widget build(BuildContext context) {
    Widget tab(int i, IconData ikon, String teks) {
      final dipilih = aktif == i;
      return Expanded(
        child: Semantics(
          selected: dipilih,
          button: true,
          child: GestureDetector(
            onTap: () => onPilih(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: dipilih ? AppColors.putih : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                boxShadow: dipilih ? AppUkuran.bayanganKartu : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    ikon,
                    size: 17,
                    color: dipilih ? AppColors.primer : AppColors.pudar,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      teks,
                      overflow: TextOverflow.ellipsis,
                      style: AppTeks.jakarta(
                        13.5,
                        tebal: FontWeight.w700,
                        warna: dipilih ? AppColors.navy : AppColors.pudar,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.abuBiru,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          tab(
            0,
            Icons.description_outlined,
            tr('Ketentuan Penggunaan', 'Terms of Use'),
          ),
          tab(
            1,
            Icons.shield_outlined,
            tr('Kebijakan Privasi', 'Privacy Policy'),
          ),
        ],
      ),
    );
  }
}

/// Kotak biru muda berisi ikon + teks.
class _KotakInfo extends StatelessWidget {
  const _KotakInfo({required this.ikon, required this.teks});
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primerLembut,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: AppColors.primer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              teks,
              style: AppTeks.jakarta(
                13,
                warna: AppColors.navy,
                tinggiBaris: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu putih berisi bagian-bagian bernomor.
class _KartuIsi extends StatelessWidget {
  const _KartuIsi({required this.bagian});
  final List<BagianLegal> bagian;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < bagian.length; i++) ...[
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primerLembut,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: AppTeks.jakarta(
                      15,
                      tebal: FontWeight.w800,
                      warna: AppColors.primer,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    bagian[i].judul,
                    style: AppTeks.jakarta(
                      17,
                      tebal: FontWeight.w800,
                      warna: AppColors.navy,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 38, top: 6, bottom: 20),
              child: Text(
                bagian[i].isi,
                style: AppTeks.jakarta(14, tinggiBaris: 1.65),
              ),
            ),
          ],
          // Catatan jujur bahwa dokumen masih draf.
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.latarLembut,
              borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.putih,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.edit_note_rounded,
                    color: AppColors.aksen,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Dokumen Draf', 'Draft Document'),
                        style: AppTeks.jakarta(
                          14,
                          tebal: FontWeight.w700,
                          warna: AppColors.navy,
                        ),
                      ),
                      Text(KontenLegal.catatanDraf, style: AppTeks.kecil),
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

/// Bilah putih menempel di bawah: centang persetujuan + "Saya Mengerti".
class _BilahPersetujuan extends StatelessWidget {
  const _BilahPersetujuan({
    required this.setuju,
    required this.onChanged,
    required this.onMengerti,
  });

  final bool setuju;
  final ValueChanged<bool> onChanged;
  final VoidCallback onMengerti;

  @override
  Widget build(BuildContext context) {
    final gayaLink = AppTeks.jakarta(
      12.5,
      tebal: FontWeight.w600,
      warna: AppColors.primer,
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KotakCentang(
                nilai: setuju,
                onChanged: onChanged,
                label: Text.rich(
                  TextSpan(
                    style: AppTeks.jakarta(12.5),
                    children: [
                      TextSpan(
                        text: tr(
                          'Saya telah membaca dan menyetujui ',
                          'I have read and agree to the ',
                        ),
                      ),
                      TextSpan(
                        text: tr('Ketentuan Penggunaan', 'Terms of Use'),
                        style: gayaLink,
                      ),
                      TextSpan(text: tr(' serta ', ' and ')),
                      TextSpan(
                        text: tr('Kebijakan Privasi', 'Privacy Policy'),
                        style: gayaLink,
                      ),
                      TextSpan(
                        text: tr(
                          ' Explore Indonesia.',
                          ' of Explore Indonesia.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TombolUtama(
                  label: tr('Saya Mengerti', 'I Understand'),
                  ikon: Icons.arrow_forward,
                  ikonDiKanan: true,
                  // null = tombol abu-abu (mati) sampai kotak dicentang.
                  onPressed: setuju ? onMengerti : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
