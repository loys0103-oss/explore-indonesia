import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/penyimpanan_lokal.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../widgets/kartu_putih.dart';
import '../../utils/bahasa.dart';

/// Halaman Pengaturan Akun (menu "Informasi Akun & Keamanan" di desain).
///
/// Menampilkan data akun dan pintasan pengaturan yang SUDAH berfungsi.
/// Menu "Lihat Ulang Perkenalan" & "Dokumentasi Komponen" dipindahkan ke
/// sini dari halaman Profil (tidak dihapus).
class PengaturanAkunScreen extends StatelessWidget {
  const PengaturanAkunScreen({super.key});

  Future<void> _lihatUlangPerkenalan(BuildContext context) async {
    await PenyimpananLokal.resetOnboarding();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, Rute.onboarding, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthRepository.instance;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Pengaturan Akun', 'Account Settings'))),
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          final p = auth.penggunaAktif;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppUkuran.tepiHalaman,
              4,
              AppUkuran.tepiHalaman,
              24,
            ),
            children: [
              KartuPutih(
                judul: tr('Informasi Akun', 'Account Information'),
                ikonJudul: Icons.badge_outlined,
                aksi: TextButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, Rute.editProfil),
                  child: Text(tr('Ubah', 'Edit')),
                ),
                child: Column(
                  children: [
                    BarisRincian(
                      label: tr('Nama', 'Name'),
                      nilai: p?.nama ?? '-',
                    ),
                    BarisRincian(
                      label: tr('Email login', 'Login email'),
                      nilai: p?.email ?? '-',
                    ),
                    BarisRincian(
                      label: tr('Telepon', 'Phone'),
                      nilai: p?.telepon ?? '-',
                    ),
                    BarisRincian(
                      label: tr('Foto profil', 'Profile photo'),
                      nilai: auth.fotoProfil == null
                          ? tr('Belum ada', 'Not set')
                          : tr('Sudah diatur', 'Set'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primerMuda,
                  borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: AppColors.primer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(
                          'Ganti email & kata sandi butuh verifikasi dari server dan akan tersedia setelah aplikasi terhubung ke API.',
                          'Changing email & password requires server verification and will be available once the app is connected to the API.',
                        ),
                        style: AppTeks.inter(12.5, warna: AppColors.navy),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              KartuPutih(
                padding: const EdgeInsets.symmetric(vertical: 6),
                // Material bening: efek sentuh ListTile tetap terlihat di
                // atas kartu putih.
                child: Material(
                  type: MaterialType.transparency,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.edit_outlined,
                          color: AppColors.primer,
                        ),
                        title: Text(tr('Edit Profil', 'Edit Profile')),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            Navigator.pushNamed(context, Rute.editProfil),
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.slideshow_outlined,
                          color: AppColors.primer,
                        ),
                        title: Text(
                          tr(
                            'Lihat Ulang Perkenalan',
                            'View Introduction Again',
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _lihatUlangPerkenalan(context),
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.widgets_outlined,
                          color: AppColors.primer,
                        ),
                        title: Text(
                          tr(
                            'Dokumentasi Komponen (Tahap 1)',
                            'Component Documentation (Stage 1)',
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(context, Rute.galeri),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
