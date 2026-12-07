import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/favorit_repository.dart';
import '../../data/notifikasi_repository.dart';
import '../../data/offline_repository.dart';
import '../../data/pemesanan_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../data/preferensi_repository.dart';
import '../../data/rencana_repository.dart';
import '../../models/status.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import '../legal/terms_screen.dart';
import '../utama/utama_screen.dart';

/// Tab Profil (design/profil.png).
///
/// Semua angka (pesanan aktif, favorit, notifikasi baru) diambil dari
/// repository dan ikut berubah otomatis. Setiap menu membuka halaman
/// yang berfungsi; tidak ada tombol pajangan.
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key, required this.onPindahTab});

  final ValueChanged<int> onPindahTab;

  Future<void> _konfirmasiKeluar(BuildContext context) async {
    final yakin = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.putih,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const _LembarKeluar(),
    );
    if (yakin != true || !context.mounted) return;

    // Hanya sesi yang dihapus; riwayat pesanan tetap tersimpan.
    await AuthRepository.instance.keluar();
    if (!context.mounted) return;
    tampilkanPesan(
      context,
      tr('Kamu sudah keluar dari akun.', 'You have logged out.'),
    );
    Navigator.pushNamedAndRemoveUntil(context, Rute.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthRepository.instance;
    final pesanan = PemesananRepository.instance;
    final server = PesananServerRepository.instance;
    final favorit = FavoritRepository.instance;
    final notif = NotifikasiRepository.instance;
    final pref = PreferensiRepository.instance;
    final rencana = RencanaRepository.instance;
    final offline = OfflineRepository.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([
        auth,
        pesanan,
        server,
        favorit,
        notif,
        pref,
        rencana,
        offline,
      ]),
      builder: (context, _) {
        final p = auth.penggunaAktif;
        // Mode server (Langkah 7B): angka dari pesanan di API Laravel.
        final modeServer = PesananServerRepository.pakaiApi;
        final aktif = modeServer
            ? server.jumlahAktif
            : pesanan.pesananAktif().length;
        final dikunjungi = modeServer
            ? server.jumlahDestinasiSelesai
            : {
                for (final x in pesanan.pesananSaya())
                  if (x.status == StatusPemesanan.selesai) x.wisataId,
              }.length;
        final jumlahFavorit = favorit.jumlah;
        final jumlahRencana = rencana.semua.length;
        final belumDibaca = notif.jumlahBelumDibaca;

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppUkuran.tepiHalaman,
            8,
            AppUkuran.tepiHalaman,
            24,
          ),
          children: [
            // ---- Kartu data pengguna ----
            _Kartu(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AvatarPengguna(
                      nama: p?.nama ?? '?',
                      fotoByte: auth.fotoProfil,
                      ukuran: 72,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p?.nama ?? '-',
                            style: AppTeks.jakarta(
                              19,
                              tebal: FontWeight.w800,
                              warna: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          _BarisInfo(Icons.mail_outline, p?.email ?? '-'),
                          _BarisInfo(Icons.phone_outlined, p?.telepon ?? '-'),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Tombol pensil kecil bulat (design/profil.png).
                    IconButton.filledTonal(
                      tooltip: tr('Edit Profil', 'Edit Profile'),
                      onPressed: () =>
                          Navigator.pushNamed(context, Rute.editProfil),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primerMuda,
                        foregroundColor: AppColors.primer,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // ---- Angka ringkas ----
            Row(
              children: [
                Expanded(
                  child: _KotakAngka(
                    ikon: Icons.explore_outlined,
                    angka: dikunjungi,
                    label: tr('Destinasi\nDikunjungi', 'Places\nVisited'),
                    onTap: () => onPindahTab(UtamaScreen.tabPesanan),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KotakAngka(
                    ikon: Icons.favorite,
                    warnaIkon: AppColors.favorit,
                    angka: jumlahFavorit,
                    label: tr('Destinasi\nFavorit', 'Favorite\nPlaces'),
                    onTap: () => onPindahTab(UtamaScreen.tabFavorit),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            _JudulKelompok(tr('AKTIVITAS WISATA', 'TRAVEL ACTIVITY')),
            _Kartu(
              child: Column(
                children: [
                  _ItemMenu(
                    ikon: Icons.confirmation_number_outlined,
                    judul: tr('Pesanan Saya', 'My Bookings'),
                    lencana: aktif > 0
                        ? '$aktif ${tr('Aktif', 'Active')}'
                        : null,
                    onTap: () => onPindahTab(UtamaScreen.tabPesanan),
                  ),
                  _ItemMenu(
                    ikon: Icons.favorite_border_rounded,
                    judul: tr('Destinasi Favorit', 'Favorite Places'),
                    keterangan: tr(
                      '$jumlahFavorit item',
                      '$jumlahFavorit items',
                    ),
                    onTap: () => onPindahTab(UtamaScreen.tabFavorit),
                  ),
                  _ItemMenu(
                    ikon: Icons.map_outlined,
                    judul: tr('Rencana Perjalanan', 'Trip Plans'),
                    keterangan: tr(
                      '$jumlahRencana rencana',
                      '$jumlahRencana plans',
                    ),
                    onTap: () => Navigator.pushNamed(context, Rute.rencana),
                  ),
                  _ItemMenu(
                    ikon: Icons.download_for_offline_outlined,
                    judul: tr('Mode Perjalanan Offline', 'Offline Travel Mode'),
                    keterangan: offline.kosong
                        ? null
                        : tr(
                            '${offline.destinasi.length + offline.tiket.length} tersimpan',
                            '${offline.destinasi.length + offline.tiket.length} saved',
                          ),
                    onTap: () => Navigator.pushNamed(context, Rute.modeOffline),
                  ),
                  _ItemMenu(
                    ikon: Icons.groups_2_outlined,
                    judul: tr('Rencana Liburan Bersama', 'Group Trip Plans'),
                    onTap: () => Navigator.pushNamed(context, Rute.liburanBersama),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _JudulKelompok(tr('PREFERENSI & AKUN', 'PREFERENCES & ACCOUNT')),
            _Kartu(
              child: Column(
                children: [
                  _ItemMenu(
                    ikon: Icons.manage_accounts_outlined,
                    judul: tr('Pengaturan Akun', 'Account Settings'),
                    onTap: () =>
                        Navigator.pushNamed(context, Rute.pengaturanAkun),
                  ),
                  _ItemMenu(
                    ikon: Icons.notifications_none_rounded,
                    judul: tr('Notifikasi', 'Notifications'),
                    lencana: belumDibaca > 0
                        ? '$belumDibaca ${tr('baru', 'new')}'
                        : null,
                    onTap: () => Navigator.pushNamed(context, Rute.notifikasi),
                  ),
                  _ItemMenu(
                    ikon: Icons.language_rounded,
                    judul: tr('Bahasa & Mata Uang', 'Language & Currency'),
                    keterangan: '${pref.bahasa.nama} • ${pref.mataUang.kode}',
                    onTap: () => Navigator.pushNamed(context, Rute.bahasa),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _JudulKelompok(tr('BANTUAN & LAINNYA', 'HELP & MORE')),
            _Kartu(
              child: Column(
                children: [
                  _ItemMenu(
                    ikon: Icons.support_agent_rounded,
                    judul: tr('Pusat Bantuan', 'Help Center'),
                    onTap: () => Navigator.pushNamed(context, Rute.bantuan),
                  ),
                  _ItemMenu(
                    ikon: Icons.eco_outlined,
                    judul: tr('Wisata Ramah Lingkungan', 'Eco-Friendly Travel'),
                    onTap: () => Navigator.pushNamed(context, Rute.tips),
                  ),
                  _ItemMenu(
                    ikon: Icons.privacy_tip_outlined,
                    judul: tr(
                      'Ketentuan & Kebijakan Privasi',
                      'Terms & Privacy Policy',
                    ),
                    // Dibuka hanya untuk dibaca (tanpa minta persetujuan).
                    onTap: () => Navigator.pushNamed(
                      context,
                      Rute.ketentuan,
                      arguments: TermsScreen.hanyaBaca,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ---- Keluar akun ----
            _Kartu(
              child: InkWell(
                onTap: () => _konfirmasiKeluar(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.logout_rounded, color: AppColors.bahaya),
                      const SizedBox(width: 8),
                      Text(
                        tr('Keluar Akun', 'Log Out'),
                        style: AppTeks.jakarta(
                          15,
                          tebal: FontWeight.w700,
                          warna: AppColors.bahaya,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text('Explore Indonesia v1.0.0', style: AppTeks.kecil),
            ),
          ],
        );
      },
    );
  }
}

/// Isi lembar konfirmasi keluar akun (design/Konfirmasi Keluar Akun).
class _LembarKeluar extends StatelessWidget {
  const _LembarKeluar();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.bahayaMuda,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded, color: AppColors.bahaya),
            ),
            const SizedBox(height: 14),
            Text(
              tr('Keluar dari akun?', 'Log out of your account?'),
              style: AppTeks.judulBagian,
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'E-tiket dan riwayat pesananmu tetap aman. Kamu perlu masuk lagi untuk melihat pesanan dan favoritmu.',
                'Your e-tickets and booking history stay safe. You will need to log in again to see your bookings and favorites.',
              ),
              textAlign: TextAlign.center,
              style: AppTeks.jakarta(14, warna: AppColors.pudar),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: TombolUtama(
                label: tr('Ya, Keluar', 'Yes, Log Out'),
                ikon: Icons.logout_rounded,
                gaya: GayaTombol.bahaya,
                onPressed: () => Navigator.pop(context, true),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TombolUtama(
                label: tr('Batal', 'Cancel'),
                gaya: GayaTombol.garis,
                onPressed: () => Navigator.pop(context, false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Material(color: Colors.transparent, child: child),
    );
  }
}

class _KotakAngka extends StatelessWidget {
  const _KotakAngka({
    required this.ikon,
    required this.angka,
    required this.label,
    required this.onTap,
    this.warnaIkon = AppColors.primer,
  });

  final IconData ikon;
  final int angka;
  final String label;
  final VoidCallback onTap;
  final Color warnaIkon;

  @override
  Widget build(BuildContext context) {
    return _Kartu(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primerMuda,
                child: Icon(ikon, size: 18, color: warnaIkon),
              ),
              const SizedBox(height: 6),
              Text(
                '$angka',
                style: AppTeks.jakarta(
                  22,
                  tebal: FontWeight.w800,
                  warna: AppColors.navy,
                ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTeks.inter(12, warna: AppColors.teks),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JudulKelompok extends StatelessWidget {
  const _JudulKelompok(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        teks,
        style: AppTeks.jakarta(
          12.5,
          tebal: FontWeight.w700,
          warna: AppColors.teks,
        ).copyWith(letterSpacing: 0.6),
      ),
    );
  }
}

class _BarisInfo extends StatelessWidget {
  const _BarisInfo(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(ikon, size: 15, color: AppColors.pudar),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              teks,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTeks.jakarta(13, warna: AppColors.teks),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.ikon,
    required this.judul,
    required this.onTap,
    this.keterangan,
    this.lencana,
  });

  final IconData ikon;
  final String judul;
  final VoidCallback onTap;
  final String? keterangan; // teks kecil abu di kanan, misal "4 item"
  final String? lencana; // pil biru di kanan, misal "2 Aktif"

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: AppColors.primerLembut,
          shape: BoxShape.circle,
        ),
        child: Icon(ikon, color: AppColors.primer, size: 20),
      ),
      title: Text(
        judul,
        style: AppTeks.jakarta(
          15,
          tebal: FontWeight.w600,
          warna: AppColors.navy,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lencana != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                lencana!,
                style: AppTeks.inter(
                  11,
                  tebal: FontWeight.w700,
                  warna: AppColors.putih,
                ),
              ),
            ),
          if (keterangan != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                keterangan!,
                textAlign: TextAlign.right,
                style: AppTeks.inter(11.5, warna: AppColors.pudar),
              ),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: AppColors.teks),
        ],
      ),
    );
  }
}
