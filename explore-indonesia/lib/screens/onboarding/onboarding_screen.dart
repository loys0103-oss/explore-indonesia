import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/konten_onboarding.dart';
import '../../data/penyimpanan_lokal.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../widgets/baris_tautan.dart';
import '../../widgets/onboarding/indikator_halaman.dart';
import '../../widgets/onboarding/kartu_foto_onboarding.dart';
import '../../widgets/onboarding/teks_slide_onboarding.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import '../../utils/bahasa.dart';

/// Halaman perkenalan 3 slide (design/Onboarding.png).
///
/// - Slide digeser dengan PageView + PageController (jari atau mouse).
/// - "Lanjut" -> slide berikutnya. Di slide terakhir menjadi "Mulai Jelajahi".
/// - "Lewati", "Mulai Jelajahi", dan "Masuk" -> Login.
/// - Setelah selesai, status disimpan di SharedPreferences, sehingga
///   Onboarding tidak muncul lagi (kecuali di-reset dari menu Profil).
/// - Pindah halaman memakai pushNamedAndRemoveUntil, jadi Onboarding
///   dibuang dari tumpukan dan tombol Back tidak bisa kembali ke sini.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // PageController = "remote" untuk menggeser PageView lewat kode.
  final _pengendali = PageController();
  int _slide = 0;
  bool _sedangKeluar = false; // cegah tombol ditekan dua kali

  static const _durasiGeser = Duration(milliseconds: 350);

  bool get _slideTerakhir => _slide == kontenOnboarding.length - 1;

  @override
  void dispose() {
    _pengendali.dispose();
    super.dispose();
  }

  void _keSlide(int i) {
    if (i < 0 || i >= kontenOnboarding.length) return;
    _pengendali.animateToPage(i, duration: _durasiGeser, curve: Curves.easeOut);
  }

  /// Onboarding selesai: catat, lalu ke Login (atau Beranda kalau
  /// pengguna sudah masuk dan sedang melihat ulang perkenalan).
  Future<void> _selesai() async {
    if (_sedangKeluar) return;
    _sedangKeluar = true;
    await PenyimpananLokal.tandaiOnboardingSelesai();
    if (!mounted) return;
    final tujuan = AuthRepository.instance.sudahMasuk
        ? Rute.beranda
        : Rute.login;
    Navigator.pushNamedAndRemoveUntil(context, tujuan, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final slide = kontenOnboarding[_slide];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 8),
              // ---- Baris atas: label merek + "Lewati" ----
              Row(
                children: [
                  const Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _LabelMerek(),
                    ),
                  ),
                  // Disembunyikan di slide terakhir tanpa menggeser letak.
                  Visibility(
                    visible: !_slideTerakhir,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: TextButton(
                      onPressed: _selesai,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.teks,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(tr('Lewati', 'Skip')),
                          Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ---- Foto besar yang bisa digeser ----
              Expanded(
                child: PageView.builder(
                  controller: _pengendali,
                  itemCount: kontenOnboarding.length,
                  onPageChanged: (i) => setState(() => _slide = i),
                  itemBuilder: (context, i) => KartuFotoOnboarding(
                    slide: kontenOnboarding[i],
                    onFavorit: () => tampilkanPesan(
                      context,
                      tr(
                        'Masuk ke akunmu dulu untuk menyimpan destinasi favorit.',
                        'Log in first to save favorite destinations.',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              IndikatorHalaman(
                jumlah: kontenOnboarding.length,
                aktif: _slide,
                onPilih: _keSlide,
              ),
              const SizedBox(height: 12),

              // ---- Teks slide (berganti halus mengikuti foto) ----
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (detail) {
                  final kecepatan = detail.primaryVelocity ?? 0;
                  if (kecepatan < -200) _keSlide(_slide + 1);
                  if (kecepatan > 200) _keSlide(_slide - 1);
                },
                child: AnimatedSwitcher(
                  duration: _durasiGeser,
                  child: TeksSlideOnboarding(
                    key: ValueKey(_slide),
                    slide: slide,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ---- Tombol utama (biru laut sesuai desain) ----
              SizedBox(
                width: double.infinity,
                child: TombolUtama(
                  label: _slideTerakhir
                      ? tr('Mulai Jelajahi', 'Start Exploring')
                      : tr('Lanjut', 'Next'),
                  ikon: Icons.arrow_forward,
                  ikonDiKanan: true,
                  gaya: GayaTombol.laut,
                  onPressed: _slideTerakhir
                      ? _selesai
                      : () => _keSlide(_slide + 1),
                ),
              ),

              // ---- Kembali + "Sudah punya akun? Masuk" ----
              Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: _slide > 0
                        ? IconButton(
                            tooltip: tr('Slide sebelumnya', 'Previous slide'),
                            onPressed: () => _keSlide(_slide - 1),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: AppColors.navy,
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: BarisTautan(
                      pertanyaan: tr(
                        'Sudah punya akun?',
                        'Already have an account?',
                      ),
                      tautan: tr('Masuk', 'Log In'),
                      kecil: true,
                      onTap: _selesai,
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label "NUSANTARA GO" di kiri atas (sesuai desain Figma).
class _LabelMerek extends StatelessWidget {
  const _LabelMerek();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.biruLautMuda,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.explore_outlined,
            size: 15,
            color: AppColors.biruLautTua,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              labelMerekOnboarding,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTeks.jakarta(
                11.5,
                tebal: FontWeight.w700,
                warna: AppColors.biruLautTua,
              ).copyWith(letterSpacing: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
