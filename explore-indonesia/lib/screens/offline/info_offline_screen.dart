import 'package:flutter/material.dart';

import '../../data/konten_bantuan.dart';
import '../../data/offline_repository.dart';
import '../../data/rencana_repository.dart';
import '../../data/status_koneksi.dart';
import '../../models/data_offline.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/indikator_koneksi.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/lencana.dart';
import '../../widgets/pesan_singkat.dart';
import 'lencana_status_tiket.dart';

/// Informasi satu destinasi yang sudah diunduh. Argumen: id destinasi (int).
///
/// Semua isi dibaca dari penyimpanan lokal (OfflineRepository), TIDAK dari
/// server, jadi halaman ini tetap terbuka tanpa internet.
class InfoOfflineScreen extends StatefulWidget {
  const InfoOfflineScreen({super.key});

  @override
  State<InfoOfflineScreen> createState() => _InfoOfflineScreenState();
}

class _InfoOfflineScreenState extends State<InfoOfflineScreen> {
  bool _memperbarui = false;

  int get _id {
    final arg = ModalRoute.of(context)?.settings.arguments;
    return arg is int ? arg : -1;
  }

  Future<void> _perbarui() async {
    setState(() => _memperbarui = true);
    try {
      await OfflineRepository.instance.unduhDestinasi(_id);
      if (mounted) {
        tampilkanPesan(
          context,
          tr('Informasi sudah diperbarui.', 'Information updated.'),
        );
      }
    } on OfflineException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    } finally {
      if (mounted) setState(() => _memperbarui = false);
    }
  }

  Future<void> _hapus(DestinasiOffline d) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Hapus Unduhan', 'Delete Download')),
        content: Text(
          tr(
            'Hapus unduhan ${d.nama}? E-tiket destinasi ini juga ikut dihapus dari perangkat.',
            'Delete the download for ${d.nama}? Its e-tickets will also be removed from this device.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Batal', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.bahaya),
            child: Text(tr('Hapus', 'Delete')),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    await OfflineRepository.instance.hapusDestinasi(d.id);
    if (!mounted) return;
    tampilkanPesan(
      context,
      tr('Unduhan ${d.nama} dihapus.', 'Download for ${d.nama} deleted.'),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final repo = OfflineRepository.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([
        repo,
        StatusKoneksi.instance,
        RencanaRepository.instance,
      ]),
      builder: (context, _) {
        final d = repo.cariDestinasi(_id);
        final online = StatusKoneksi.instance.online;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Informasi Offline', 'Offline Info')),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12),
                child: Center(child: LencanaKoneksi()),
              ),
            ],
          ),
          body: d == null
              ? KeadaanKosong(
                  ikon: Icons.download_for_offline_outlined,
                  judul: tr('Belum diunduh', 'Not downloaded'),
                  pesan: tr(
                    'Informasi destinasi ini belum tersimpan di perangkat.',
                    'This destination is not saved on this device.',
                  ),
                )
              : _isi(d, repo.tiketUntuk(d), online),
        );
      },
    );
  }

  Widget _isi(DestinasiOffline d, List<TiketOffline> tiket, bool online) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppUkuran.tepiHalaman,
        8,
        AppUkuran.tepiHalaman,
        28,
      ),
      children: [
        GambarWisata(
          url: d.fotoUtama,
          height: 180,
          width: double.infinity,
          radius: AppUkuran.sudutBesar,
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (d.namaKategori.isNotEmpty)
              Lencana(teks: trNama(d.namaKategori)),
            Lencana.sukses(
              teks: tr('Tersimpan offline', 'Saved offline'),
              ikon: Icons.offline_pin_rounded,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(d.nama, style: AppTeks.judulHalaman),
        Text(d.lokasi, style: AppTeks.jakarta(13.5, warna: AppColors.teks)),
        const SizedBox(height: 16),

        KartuPutih(
          judul: tr('Alamat & Lokasi', 'Address & Location'),
          ikonJudul: Icons.location_on_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.alamat.isEmpty ? d.lokasi : d.alamat, style: AppTeks.isi),
              if (d.punyaKoordinat) ...[
                const SizedBox(height: 6),
                SelectableText(
                  tr(
                    'Koordinat: ${d.latitude}, ${d.longitude}',
                    'Coordinates: ${d.latitude}, ${d.longitude}',
                  ),
                  style: AppTeks.kecil,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        KartuPutih(
          judul: tr('Jam Operasional', 'Opening Hours'),
          ikonJudul: Icons.schedule_rounded,
          child: Text(
            d.jamOperasional.isEmpty
                ? tr('Belum tersedia', 'Not available')
                : d.jamOperasional,
            style: AppTeks.isi,
          ),
        ),
        const SizedBox(height: 12),
        KartuPutih(
          judul: tr('Kontak Pengelola', 'Management Contact'),
          ikonJudul: Icons.support_agent_rounded,
          child: d.kontak.isNotEmpty
              ? _KontakPengelola(kontak: d.kontak)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        'Kontak pengelola belum diisi admin untuk destinasi ini. Untuk bantuan, hubungi Pusat Bantuan Explore Indonesia:',
                        'The admin has not added a management contact for this destination yet. For help, contact the Explore Indonesia Help Center:',
                      ),
                      style: AppTeks.jakarta(13, warna: AppColors.teks),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      KontenBantuan.emailContoh,
                      style: AppTeks.jakarta(
                        13.5,
                        tebal: FontWeight.w700,
                        warna: AppColors.primer,
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        KartuPutih(
          judul: tr('Tentang Destinasi', 'About the Destination'),
          ikonJudul: Icons.info_outline_rounded,
          child: Text(
            d.deskripsi.isEmpty ? '-' : d.deskripsi,
            style: AppTeks.isi,
          ),
        ),
        const SizedBox(height: 12),
        KartuPutih(
          judul: tr('Pesanan Kunjungan', 'Visit Bookings'),
          ikonJudul: Icons.event_note_outlined,
          child: d.rencana.isEmpty
              ? Text(
                  tr(
                    'Belum ada pesanan untuk destinasi ini.',
                    'No bookings for this destination yet.',
                  ),
                  style: AppTeks.jakarta(13, warna: AppColors.teks),
                )
              : Column(
                  children: [
                    for (final r in d.rencana) _BarisRencana(rencana: r),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _JadwalDestinasi(destinasiId: d.id),
        const SizedBox(height: 12),
        KartuPutih(
          judul: tr('E-Tiket Tersimpan', 'Saved E-Tickets'),
          ikonJudul: Icons.confirmation_number_outlined,
          child: tiket.isEmpty
              ? Text(
                  tr(
                    'Belum ada e-tiket tersimpan untuk destinasi ini.',
                    'No saved e-tickets for this destination.',
                  ),
                  style: AppTeks.jakarta(13, warna: AppColors.teks),
                )
              : Column(
                  children: [
                    for (final t in tiket)
                      Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            t.kode,
                            style: AppTeks.jakarta(
                              14,
                              tebal: FontWeight.w700,
                              warna: AppColors.navy,
                            ),
                          ),
                          subtitle: Text(
                            tr('${t.jumlah} orang', '${t.jumlah} people'),
                            style: AppTeks.kecil,
                          ),
                          trailing: LencanaStatusTiket(tiket: t),
                          onTap: () => Navigator.pushNamed(
                            context,
                            Rute.eTiketOffline,
                            arguments: t.pesananId,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Text(
          tr(
            'Diunduh ${Format.tanggalJam(d.diunduhPada)} • diperbarui ${Format.tanggalJam(d.diperbaruiPada)}',
            'Downloaded ${Format.tanggalJam(d.diunduhPada)} • updated ${Format.tanggalJam(d.diperbaruiPada)}',
          ),
          style: AppTeks.kecil,
        ),
        const SizedBox(height: 12),
        if (_memperbarui)
          const LinearProgressIndicator(minHeight: 6)
        else
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: online ? _perbarui : null,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(tr('Perbarui Data', 'Update Data')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('hapus-info-offline'),
                  onPressed: () => _hapus(d),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    textStyle: AppTeks.jakarta(14, tebal: FontWeight.w600),
                    foregroundColor: AppColors.bahaya,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(tr('Hapus Unduhan', 'Delete')),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Kontak pengelola dari server (kolom `kontak` di tabel destinasi).
class _KontakPengelola extends StatelessWidget {
  const _KontakPengelola({required this.kontak});
  final String kontak;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SelectableText(
            kontak,
            key: const ValueKey('kontak-pengelola-offline'),
            style: AppTeks.jakarta(
              14,
              tebal: FontWeight.w700,
              warna: AppColors.navy,
            ),
          ),
        ),
        IconButton(
          tooltip: tr('Salin kontak', 'Copy contact'),
          onPressed: () => salinTeks(
            context,
            kontak,
            pesan: tr('Kontak disalin', 'Contact copied'),
          ),
          icon: const Icon(Icons.copy_rounded, color: AppColors.primer),
        ),
      ],
    );
  }
}

/// Jadwal Rencana Perjalanan (menu Rencana Perjalanan) yang memuat
/// destinasi ini. Jadwal disimpan di perangkat, jadi bisa dibuka offline.
class _JadwalDestinasi extends StatelessWidget {
  const _JadwalDestinasi({required this.destinasiId});
  final int destinasiId;

  @override
  Widget build(BuildContext context) {
    final baris = [
      for (final r in RencanaRepository.instance.semua)
        for (final k in r.kunjungan)
          if (k.wisataId == destinasiId) (rencana: r, hari: k.hari),
    ];
    return KartuPutih(
      judul: tr('Jadwal Rencana Perjalanan', 'Trip Plan Schedule'),
      ikonJudul: Icons.map_outlined,
      child: baris.isEmpty
          ? Text(
              tr(
                'Destinasi ini belum masuk jadwal Rencana Perjalanan. Tambahkan lewat tombol "Tambah ke Rencana" di halaman detail wisata.',
                'This destination is not in any trip plan yet. Add it with "Add to Plan" on the destination page.',
              ),
              style: AppTeks.jakarta(13, warna: AppColors.teks),
            )
          : Column(
              children: [
                for (final b in baris)
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      key: ValueKey(
                        'jadwal-info-offline-${b.rencana.id}-${b.hari}',
                      ),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.event_outlined,
                        color: AppColors.primer,
                      ),
                      title: Text(
                        b.rencana.judul,
                        style: AppTeks.jakarta(
                          14,
                          tebal: FontWeight.w700,
                          warna: AppColors.navy,
                        ),
                      ),
                      subtitle: Text(
                        tr(
                          'Hari ${b.hari} • ${Format.tanggal(b.rencana.tanggalHari(b.hari))}',
                          'Day ${b.hari} • ${Format.tanggal(b.rencana.tanggalHari(b.hari))}',
                        ),
                        style: AppTeks.kecil,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pushNamed(
                        context,
                        Rute.detailRencana,
                        arguments: b.rencana.id,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _BarisRencana extends StatelessWidget {
  const _BarisRencana({required this.rencana});
  final RencanaOffline rencana;

  @override
  Widget build(BuildContext context) {
    final r = rencana;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.event_available_outlined,
            size: 18,
            color: AppColors.primer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.tanggalKunjungan == null
                      ? r.tglKunjung
                      : Format.tanggal(r.tanggalKunjungan!),
                  style: AppTeks.jakarta(
                    13.5,
                    tebal: FontWeight.w700,
                    warna: AppColors.navy,
                  ),
                ),
                Text(
                  tr(
                    '${r.kode} • ${r.jumlah} orang • ${Format.rupiah(r.total)}',
                    '${r.kode} • ${r.jumlah} people • ${Format.rupiah(r.total)}',
                  ),
                  style: AppTeks.kecil,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(child: Lencana(teks: r.status)),
        ],
      ),
    );
  }
}
