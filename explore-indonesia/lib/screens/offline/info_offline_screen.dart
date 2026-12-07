import 'package:flutter/material.dart';

import '../../data/konten_bantuan.dart';
import '../../data/offline_repository.dart';
import '../../data/status_koneksi.dart';
import '../../models/data_offline.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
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
      listenable: Listenable.merge([repo, StatusKoneksi.instance]),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'Kontak pengelola belum tersedia di data destinasi. Untuk bantuan, hubungi Pusat Bantuan Explore Indonesia:',
                  'The management contact is not yet available in the destination data. For help, contact the Explore Indonesia Help Center:',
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
          judul: tr('Rencana Perjalanan', 'Trip Plans'),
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
