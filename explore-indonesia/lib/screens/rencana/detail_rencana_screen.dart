import 'package:flutter/material.dart';

import '../../data/rencana_repository.dart';
import '../../models/rencana_perjalanan.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/pesan_singkat.dart';
import 'widgets/kartu_anggaran.dart';
import 'widgets/lembar_form_rencana.dart';
import 'widgets/lembar_saran_jadwal.dart';
import 'widgets/lembar_ubah_kunjungan.dart';

/// Halaman jadwal satu rencana perjalanan:
/// ringkasan anggaran + daftar kunjungan per hari.
///
/// Dibuka dengan id rencana:
///   Navigator.pushNamed(context, Rute.detailRencana, arguments: rencana.id);
class DetailRencanaScreen extends StatelessWidget {
  const DetailRencanaScreen({super.key, this.rencanaId});

  /// Boleh diisi langsung (dipakai tes). Kalau null, dibaca dari argumen rute.
  final int? rencanaId;

  int _id(BuildContext context) {
    if (rencanaId != null) return rencanaId!;
    final arg = ModalRoute.of(context)?.settings.arguments;
    return arg is int ? arg : -1;
  }

  Future<void> _hapusRencana(BuildContext context, RencanaPerjalanan r) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Hapus rencana?', 'Delete plan?')),
        content: Text(
          tr(
            'Rencana "${r.judul}" beserta semua jadwalnya akan dihapus dari perangkat ini.',
            'The plan "${r.judul}" and its whole schedule will be removed from this device.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Batal', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bahaya),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Hapus', 'Delete')),
          ),
        ],
      ),
    );
    if (yakin != true || !context.mounted) return;
    // Pesan & kembali dulu, baru hapus, supaya halaman ini tidak sempat
    // menampilkan "Rencana tidak ditemukan".
    tampilkanPesan(context, tr('Rencana dihapus', 'Plan deleted'));
    Navigator.pop(context);
    await RencanaRepository.instance.hapus(r.id);
  }

  @override
  Widget build(BuildContext context) {
    final repo = RencanaRepository.instance;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final r = repo.ambil(_id(context));
        if (r == null) {
          return Scaffold(
            appBar: AppBar(),
            body: KeadaanKosong(
              ikon: Icons.event_busy_outlined,
              judul: tr('Rencana tidak ditemukan', 'Plan not found'),
              pesan: tr(
                'Rencana ini mungkin sudah dihapus.',
                'This plan may have been deleted.',
              ),
              labelTombol: tr('Kembali', 'Back'),
              onTombol: () => Navigator.pop(context),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Rencana Perjalanan', 'Trip Plan')),
            actions: [
              IconButton(
                tooltip: tr('Ubah rencana', 'Edit plan'),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => LembarFormRencana.buka(context, lama: r),
              ),
              IconButton(
                tooltip: tr('Hapus rencana', 'Delete plan'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _hapusRencana(context, r),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppUkuran.tepiHalaman,
                8,
                AppUkuran.tepiHalaman,
                32,
              ),
              children: [
                Text(r.judul, style: AppTeks.judulHalaman),
                const SizedBox(height: 6),
                _InfoBaris(
                  ikon: Icons.date_range_outlined,
                  teks: r.jumlahHari == 1
                      ? Format.tanggal(r.tanggalMulai)
                      : '${Format.tanggalPendek(r.tanggalMulai)} - ${Format.tanggalPendek(r.tanggalSelesai)} (${tr('${r.jumlahHari} hari', '${r.jumlahHari} days')})',
                ),
                _InfoBaris(
                  ikon: Icons.group_outlined,
                  teks: tr(
                    '${r.jumlahOrang} orang',
                    '${r.jumlahOrang} ${r.jumlahOrang == 1 ? 'person' : 'people'}',
                  ),
                ),
                const SizedBox(height: 16),
                KartuAnggaran(rencana: r),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Jadwal Harian', 'Daily Schedule'),
                        style: AppTeks.judulBagian,
                      ),
                    ),
                    // Saran jadwal otomatis baru berguna kalau ada >= 2
                    // destinasi. Sebaris dengan judul supaya tidak
                    // menambah tinggi halaman.
                    if (r.kunjungan.length >= 2)
                      TextButton.icon(
                        key: const ValueKey('tombol-saran-jadwal'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                        label: Text(tr('Saran Jadwal', 'Suggest')),
                        onPressed: () =>
                            LembarSaranJadwal.buka(context, rencana: r),
                      ),
                  ],
                ),
                Text(
                  tr(
                    'Tambah destinasi lewat tombol "Tambah ke Rencana" di halaman destinasi.',
                    'Add places with the "Add to Plan" button on a destination page.',
                  ),
                  style: AppTeks.kecil,
                ),
                const SizedBox(height: 12),
                for (var h = 1; h <= r.jumlahHari; h++)
                  _BagianHari(rencana: r, hari: h),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InfoBaris extends StatelessWidget {
  const _InfoBaris({required this.ikon, required this.teks});

  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(ikon, size: 17, color: AppColors.primer),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            teks,
            style: AppTeks.jakarta(13.5, warna: AppColors.teks),
          ),
        ),
      ],
    ),
  );
}

/// Satu hari di jadwal: judul hari + kunjungan-kunjungannya.
class _BagianHari extends StatelessWidget {
  const _BagianHari({required this.rencana, required this.hari});

  final RencanaPerjalanan rencana;
  final int hari;

  @override
  Widget build(BuildContext context) {
    final daftar = rencana.kunjunganHari(hari);
    final biayaHari = daftar.fold<int>(0, (n, k) => n + k.biayaPerOrang);
    return Container(
      key: ValueKey('hari-$hari'),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr('Hari', 'Day')} $hari',
                        style: AppTeks.jakarta(
                          16,
                          tebal: FontWeight.w800,
                          warna: AppColors.navy,
                        ),
                      ),
                      Text(
                        Format.tanggal(rencana.tanggalHari(hari)),
                        style: AppTeks.kecil,
                      ),
                    ],
                  ),
                ),
                if (daftar.isNotEmpty)
                  Text(
                    tr(
                      '${Format.rupiah(biayaHari)}/orang',
                      '${Format.rupiah(biayaHari)}/person',
                    ),
                    style: AppTeks.jakarta(
                      13,
                      tebal: FontWeight.w700,
                      warna: AppColors.primer,
                    ),
                  ),
              ],
            ),
          ),
          if (daftar.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                tr(
                  'Belum ada destinasi di hari ini.',
                  'No places on this day yet.',
                ),
                style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
              ),
            )
          else
            for (var i = 0; i < daftar.length; i++)
              _BarisKunjungan(
                rencana: rencana,
                kunjungan: daftar[i],
                nomor: i + 1,
                pertama: i == 0,
                terakhir: i == daftar.length - 1,
              ),
        ],
      ),
    );
  }
}

enum _AksiKunjungan { atur, lihat, hapus }

class _BarisKunjungan extends StatelessWidget {
  const _BarisKunjungan({
    required this.rencana,
    required this.kunjungan,
    required this.nomor,
    required this.pertama,
    required this.terakhir,
  });

  final RencanaPerjalanan rencana;
  final KunjunganRencana kunjungan;
  final int nomor;
  final bool pertama;
  final bool terakhir;

  Future<void> _aksi(BuildContext context, _AksiKunjungan aksi) async {
    final repo = RencanaRepository.instance;
    final k = kunjungan;
    switch (aksi) {
      case _AksiKunjungan.atur:
        await LembarUbahKunjungan.buka(context, rencana: rencana, kunjungan: k);
      case _AksiKunjungan.lihat:
        await Navigator.pushNamed(context, Rute.detail, arguments: k.wisataId);
      case _AksiKunjungan.hapus:
        await repo.hapusKunjungan(rencana.id, k.id);
        if (!context.mounted) return;
        tampilkanPesan(
          context,
          tr(
            '${k.namaWisata} dihapus dari rencana',
            '${k.namaWisata} removed from the plan',
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = kunjungan;
    final repo = RencanaRepository.instance;
    return Container(
      key: ValueKey('kunjungan-${k.id}'),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.garis)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nomor urut kunjungan di hari ini.
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primer,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$nomor',
              style: AppTeks.inter(
                12,
                tebal: FontWeight.w700,
                warna: AppColors.putih,
              ),
            ),
          ),
          const SizedBox(width: 10),
          ExcludeSemantics(
            child: GambarWisata(url: k.fotoUtama, width: 56, height: 56),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(k.namaWisata, style: AppTeks.subjudul),
                if (k.lokasi.isNotEmpty) Text(k.lokasi, style: AppTeks.kecil),
                const SizedBox(height: 4),
                Text(
                  [
                    '${tr('Tiket', 'Ticket')} ${Format.rupiah(k.hargaTiket)}',
                    if (k.biayaTransportasi > 0)
                      '${tr('Transport', 'Transport')} ${Format.rupiah(k.biayaTransportasi)}',
                    if (k.biayaMakan > 0)
                      '${tr('Makan', 'Meals')} ${Format.rupiah(k.biayaMakan)}',
                  ].join(' • '),
                  style: AppTeks.inter(11.5, warna: AppColors.teks),
                ),
                if (k.catatan.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    k.catatan,
                    style: AppTeks.jakarta(12.5, warna: AppColors.pudar),
                  ),
                ],
                if (k.biayaTransportasi == 0 && k.biayaMakan == 0)
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => _aksi(context, _AksiKunjungan.atur),
                    child: Text(
                      tr(
                        '+ Isi biaya transportasi & makan',
                        '+ Add transport & meal costs',
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: tr('Pindah ke atas', 'Move up'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.keyboard_arrow_up),
                onPressed: pertama
                    ? null
                    : () => repo.geserKunjungan(rencana.id, k.id, naik: true),
              ),
              IconButton(
                tooltip: tr('Pindah ke bawah', 'Move down'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.keyboard_arrow_down),
                onPressed: terakhir
                    ? null
                    : () => repo.geserKunjungan(rencana.id, k.id, naik: false),
              ),
            ],
          ),
          PopupMenuButton<_AksiKunjungan>(
            tooltip: tr('Pilihan lain', 'More options'),
            onSelected: (a) => _aksi(context, a),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _AksiKunjungan.atur,
                child: Text(
                  tr('Atur hari, biaya & catatan', 'Edit day, costs & notes'),
                ),
              ),
              PopupMenuItem(
                value: _AksiKunjungan.lihat,
                child: Text(tr('Lihat destinasi', 'View destination')),
              ),
              PopupMenuItem(
                value: _AksiKunjungan.hapus,
                child: Text(
                  tr('Hapus dari rencana', 'Remove from plan'),
                  style: const TextStyle(color: AppColors.bahaya),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
