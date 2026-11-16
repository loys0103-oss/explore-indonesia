import 'package:flutter/material.dart';

import '../../data/notifikasi_repository.dart';
import '../../models/notifikasi.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../utils/teks_notifikasi.dart';
import '../../widgets/chip_pilihan.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../utils/bahasa.dart';

/// Halaman Notifikasi (design/Notifications.png).
///
/// Data dari NotifikasiRepository (dibuat LOKAL oleh aplikasi). Menekan
/// notifikasi = tandai sudah dibaca + buka pesanan terkait (kalau ada).
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  final _repo = NotifikasiRepository.instance;
  String? _kelompok; // null = semua

  @override
  void initState() {
    super.initState();
    // Pengumuman dari admin selalu diambil baru saat halaman ini dibuka.
    _repo.muatPengumuman(paksa: true);
  }

  /// Baris kecil di atas daftar kalau pengumuman dari server gagal dimuat.
  /// Notifikasi lokal (pesanan, pembayaran) tetap tampil di bawahnya.
  Widget _barisGagal(String pesan) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
    decoration: BoxDecoration(
      color: AppColors.primerMuda,
      borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
    ),
    child: Row(
      children: [
        const Icon(Icons.wifi_off_rounded, size: 18, color: AppColors.pudar),
        const SizedBox(width: 8),
        Expanded(child: Text(pesan, style: AppTeks.kecil)),
        TextButton(
          onPressed: () => _repo.muatPengumuman(paksa: true),
          child: Text(tr('Coba Lagi', 'Try Again')),
        ),
      ],
    ),
  );

  void _buka(Notifikasi n) {
    _repo.tandaiDibaca(n.id);
    if (n.pemesananId != null) {
      Navigator.pushNamed(
        context,
        Rute.detailPesanan,
        arguments: n.pemesananId,
      );
    }
  }

  /// "Hari Ini", "Kemarin", atau tanggal.
  static String _judulHari(DateTime t) {
    final hariIni = DateTime.now();
    final a = DateTime(t.year, t.month, t.day);
    final b = DateTime(hariIni.year, hariIni.month, hariIni.day);
    final selisih = b.difference(a).inDays;
    if (selisih == 0) return tr('HARI INI', 'TODAY');
    if (selisih == 1) return tr('KEMARIN', 'YESTERDAY');
    return Format.tanggalPendek(t).toUpperCase();
  }

  static String _waktuRelatif(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return tr('Baru saja', 'Just now');
    if (d.inMinutes < 60) {
      return tr('${d.inMinutes} mnt lalu', '${d.inMinutes} min ago');
    }
    if (d.inHours < 24) {
      return tr('${d.inHours} jam lalu', '${d.inHours} hr ago');
    }
    return Format.tanggalJam(t);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final semua = _repo.milikSaya();
        final belum = semua.where((n) => !n.sudahDibaca).length;
        final kelompok = {for (final n in semua) n.kategori.kelompok}.toList();
        final tampil = _kelompok == null
            ? semua
            : semua.where((n) => n.kategori.kelompok == _kelompok).toList();

        return Scaffold(
          appBar: AppBar(title: Text(tr('Notifikasi', 'Notifications'))),
          body: semua.isEmpty
              ? KeadaanKosong(
                  ikon: _repo.galatPengumuman == null
                      ? Icons.notifications_none_rounded
                      : Icons.wifi_off_rounded,
                  judul: tr('Belum ada notifikasi', 'No notifications yet'),
                  pesan:
                      _repo.galatPengumuman ??
                      tr(
                        'Info pesanan, pembayaran, dan pengingat kunjungan akan muncul di sini.',
                        'Booking, payment, and visit reminder updates will appear here.',
                      ),
                  labelTombol: _repo.galatPengumuman == null
                      ? null
                      : tr('Coba Lagi', 'Try Again'),
                  onTombol: _repo.galatPengumuman == null
                      ? null
                      : () => _repo.muatPengumuman(paksa: true),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppUkuran.tepiHalaman,
                    4,
                    AppUkuran.tepiHalaman,
                    24,
                  ),
                  children: [
                    if (_repo.galatPengumuman != null)
                      _barisGagal(_repo.galatPengumuman!),
                    // Wrap: kalau layar sempit, tombol "Tandai Semua Dibaca"
                    // turun ke baris berikutnya (tidak terpotong).
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tr('Pemberitahuan', 'Updates'),
                              style: AppTeks.judulBagian,
                            ),
                            const SizedBox(width: 8),
                            if (belum > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tr('$belum baru', '$belum new'),
                                  style: AppTeks.inter(
                                    11,
                                    tebal: FontWeight.w700,
                                    warna: AppColors.putih,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: belum == 0
                              ? null
                              : _repo.tandaiSemuaDibaca,
                          icon: const Icon(Icons.done_all_rounded, size: 18),
                          label: Text(
                            tr('Tandai Semua Dibaca', 'Mark All as Read'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChipPilihan(
                            label: tr(
                              'Semua (${semua.length})',
                              'All (${semua.length})',
                            ),
                            dipilih: _kelompok == null,
                            onTap: () => setState(() => _kelompok = null),
                          ),
                          for (final k in kelompok) ...[
                            const SizedBox(width: 8),
                            ChipPilihan(
                              label: trNama(k),
                              dipilih: _kelompok == k,
                              onTap: () => setState(() => _kelompok = k),
                            ),
                          ],
                        ],
                      ),
                    ),
                    for (var i = 0; i < tampil.length; i++) ...[
                      if (i == 0 ||
                          _judulHari(tampil[i].waktu) !=
                              _judulHari(tampil[i - 1].waktu))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                          child: Text(
                            _judulHari(tampil[i].waktu),
                            style: AppTeks.inter(
                              12,
                              tebal: FontWeight.w700,
                              warna: AppColors.teks,
                            ),
                          ),
                        ),
                      _KartuNotifikasi(
                        notifikasi: tampil[i],
                        waktu: _waktuRelatif(tampil[i].waktu),
                        onTap: () => _buka(tampil[i]),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'Notifikasi dibuat oleh aplikasi (lokal). Notifikasi dari server belum aktif.',
                        'Notifications are created by the app (local). Server notifications are not active yet.',
                      ),
                      textAlign: TextAlign.center,
                      style: AppTeks.kecil,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _KartuNotifikasi extends StatelessWidget {
  const _KartuNotifikasi({
    required this.notifikasi,
    required this.waktu,
    required this.onTap,
  });

  final Notifikasi notifikasi;
  final String waktu;
  final VoidCallback onTap;

  (Color, Color) get _warna => switch (notifikasi.kategori) {
    KategoriNotifikasi.pembayaranBerhasil => (
      AppColors.suksesMuda,
      AppColors.sukses,
    ),
    KategoriNotifikasi.pembayaranMenunggu => (
      AppColors.aksenMuda,
      AppColors.aksenTua,
    ),
    KategoriNotifikasi.pengingatKunjungan => (
      AppColors.primerLembut,
      AppColors.primer,
    ),
    KategoriNotifikasi.konfirmasiPemesanan => (
      AppColors.primerLembut,
      AppColors.primer,
    ),
    KategoriNotifikasi.informasiAplikasi => (
      AppColors.latarLembut,
      AppColors.navy,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final n = notifikasi;
    final (latarIkon, warnaIkon) = _warna;
    return Material(
      color: n.sudahDibaca ? AppColors.putih : AppColors.primerMuda,
      borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Badge(
                isLabelVisible: !n.sudahDibaca,
                smallSize: 10,
                backgroundColor: AppColors.primer,
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: latarIkon,
                  child: Icon(n.kategori.ikon, color: warnaIkon),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            teksNotifikasi(n).judul,
                            style: AppTeks.jakarta(
                              14.5,
                              tebal: n.sudahDibaca
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                              warna: AppColors.navy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          waktu,
                          style: AppTeks.inter(11, warna: AppColors.pudar),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      teksNotifikasi(n).isi,
                      style: AppTeks.jakarta(
                        13,
                        warna: AppColors.teks,
                        tinggiBaris: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.sudahDibaca
                                ? tr('Sudah dibaca', 'Read')
                                : tr('Belum dibaca', 'Unread'),
                            style: AppTeks.inter(
                              11,
                              tebal: FontWeight.w600,
                              warna: n.sudahDibaca
                                  ? AppColors.pudar
                                  : AppColors.primer,
                            ),
                          ),
                        ),
                        if (n.pemesananId != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            tr('Lihat pesanan ›', 'View booking ›'),
                            style: AppTeks.inter(
                              11.5,
                              tebal: FontWeight.w700,
                              warna: AppColors.primer,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
