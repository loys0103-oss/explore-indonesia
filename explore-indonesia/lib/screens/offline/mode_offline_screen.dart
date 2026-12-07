import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/offline_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../data/rencana_repository.dart';
import '../../data/status_koneksi.dart';
import '../../data/wisata_repository.dart';
import '../../models/data_offline.dart';
import '../../models/pesanan_server.dart';
import '../../models/rencana_perjalanan.dart';
import '../../models/wisata.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/indikator_koneksi.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/lencana.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_unduh_offline.dart';
import 'lencana_status_tiket.dart';

/// Halaman Mode Perjalanan Offline (dibuka dari Profil > Aktivitas Wisata).
///
/// Isi:
/// 1. Status koneksi, waktu sinkronisasi terakhir, ukuran penyimpanan,
///    tombol "Perbarui Data".
/// 2. Destinasi tersimpan (Buka Informasi / Hapus Unduhan).
/// 3. E-tiket tersimpan (Buka / Hapus).
/// 3b. Jadwal Rencana Perjalanan (dari menu Rencana Perjalanan). Jadwal ini
///     memang disimpan di perangkat, jadi selalu bisa dibuka tanpa internet.
/// 4. Pilihan untuk diunduh (hanya saat online): destinasi + e-tiket milik
///    pengguna yang belum disimpan.
///
/// Bagian 1–3b dibaca dari penyimpanan lokal, jadi tetap tampil tanpa internet.
class ModeOfflineScreen extends StatefulWidget {
  const ModeOfflineScreen({super.key});

  @override
  State<ModeOfflineScreen> createState() => _ModeOfflineScreenState();
}

class _ModeOfflineScreenState extends State<ModeOfflineScreen> {
  Future<List<Wisata>>? _pilihanDestinasi;
  Future<List<PesananServer>>? _pilihanTiket;
  final Set<int> _tiketSedangDisimpan = {};

  @override
  void initState() {
    super.initState();
    _muatPilihan();
    StatusKoneksi.instance.addListener(_koneksiBerubah);
  }

  @override
  void dispose() {
    StatusKoneksi.instance.removeListener(_koneksiBerubah);
    super.dispose();
  }

  /// Daftar pilihan butuh internet: dimuat ulang saat koneksi kembali.
  void _koneksiBerubah() {
    if (StatusKoneksi.instance.online && mounted) setState(_muatPilihan);
  }

  void _muatPilihan() {
    if (!StatusKoneksi.instance.online) return;
    _pilihanDestinasi = WisataRepository().ambilSemua();
    final bisaAmbilPesanan =
        PesananServerRepository.pakaiApi && AuthRepository.instance.sudahMasuk;
    _pilihanTiket = bisaAmbilPesanan
        ? PesananServerRepository.instance.muatSemua()
        : null;
  }

  Future<void> _perbarui() async {
    try {
      final hasil = await OfflineRepository.instance.perbaruiSemua();
      if (!mounted) return;
      tampilkanPesan(
        context,
        hasil.gagal == 0
            ? tr(
                'Data offline sudah diperbarui (${hasil.berhasil} item).',
                'Offline data updated (${hasil.berhasil} items).',
              )
            : tr(
                '${hasil.berhasil} item diperbarui, ${hasil.gagal} gagal. Data lama tetap disimpan.',
                '${hasil.berhasil} items updated, ${hasil.gagal} failed. Old data is kept.',
              ),
        gagal: hasil.gagal > 0,
      );
    } on OfflineException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  Future<void> _hapusDestinasi(DestinasiOffline d) async {
    final yakin = await _konfirmasiHapus(
      tr(
        'Hapus unduhan ${d.nama}? E-tiket destinasi ini juga ikut dihapus dari perangkat.',
        'Delete the download for ${d.nama}? Its e-tickets will also be removed from this device.',
      ),
    );
    if (!yakin) return;
    await OfflineRepository.instance.hapusDestinasi(d.id);
    if (mounted) {
      tampilkanPesan(
        context,
        tr('Unduhan ${d.nama} dihapus.', 'Download for ${d.nama} deleted.'),
      );
    }
  }

  Future<void> _hapusTiket(TiketOffline t) async {
    final yakin = await _konfirmasiHapus(
      tr(
        'Hapus salinan e-tiket ${t.kode} dari perangkat? E-tiket di server tidak berubah.',
        'Remove the copy of e-ticket ${t.kode} from this device? The e-ticket on the server is not changed.',
      ),
    );
    if (!yakin) return;
    await OfflineRepository.instance.hapusTiket(t.pesananId);
    if (mounted) {
      tampilkanPesan(
        context,
        tr('Salinan e-tiket dihapus.', 'E-ticket copy deleted.'),
      );
    }
  }

  Future<void> _simpanTiket(PesananServer p) async {
    setState(() => _tiketSedangDisimpan.add(p.id));
    try {
      await OfflineRepository.instance.simpanTiket(p);
      if (mounted) {
        tampilkanPesan(
          context,
          tr(
            'E-tiket ${p.kode} tersimpan untuk offline.',
            'E-ticket ${p.kode} saved for offline use.',
          ),
        );
      }
    } on OfflineException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    } finally {
      if (mounted) setState(() => _tiketSedangDisimpan.remove(p.id));
    }
  }

  Future<bool> _konfirmasiHapus(String pesan) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Hapus Unduhan', 'Delete Download')),
        content: Text(pesan),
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
    return yakin == true;
  }

  @override
  Widget build(BuildContext context) {
    final repo = OfflineRepository.instance;
    final jadwal = RencanaRepository.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Mode Perjalanan Offline', 'Offline Travel Mode')),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: LencanaKoneksi()),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([repo, StatusKoneksi.instance, jadwal]),
        builder: (context, _) {
          final online = StatusKoneksi.instance.online;
          final daftarJadwal = jadwal.semua;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppUkuran.tepiHalaman,
              8,
              AppUkuran.tepiHalaman,
              28,
            ),
            children: [
              _KartuStatus(online: online, onPerbarui: _perbarui),
              const SizedBox(height: 20),

              _Judul(
                tr('Destinasi Tersimpan', 'Saved Destinations'),
                repo.destinasi.length,
              ),
              if (repo.destinasi.isEmpty)
                _Kosong(
                  ikon: Icons.download_for_offline_outlined,
                  teks: tr(
                    'Belum ada destinasi yang diunduh. Pilih destinasi di bawah, atau tekan "Download untuk Offline" di halaman detail wisata.',
                    'No destinations downloaded yet. Pick one below, or tap "Download for Offline" on a destination page.',
                  ),
                )
              else
                for (final d in repo.destinasi) ...[
                  _KartuDestinasi(
                    destinasi: d,
                    jumlahTiket: repo.tiketUntuk(d).length,
                    onHapus: () => _hapusDestinasi(d),
                  ),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 12),

              _Judul(
                tr('E-Tiket Tersimpan', 'Saved E-Tickets'),
                repo.tiket.length,
              ),
              if (repo.tiket.isEmpty)
                _Kosong(
                  ikon: Icons.confirmation_number_outlined,
                  teks: tr(
                    'Belum ada e-tiket tersimpan. Hanya e-tiket yang sudah diterbitkan server (pesanan Dikonfirmasi/Selesai) yang bisa disimpan.',
                    'No saved e-tickets yet. Only e-tickets issued by the server (Confirmed/Completed bookings) can be saved.',
                  ),
                )
              else
                for (final t in repo.tiket) ...[
                  _KartuTiket(tiket: t, onHapus: () => _hapusTiket(t)),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 12),

              _Judul(
                tr('Jadwal Rencana Perjalanan', 'Trip Plan Schedules'),
                daftarJadwal.length,
              ),
              if (daftarJadwal.isEmpty)
                _Kosong(
                  ikon: Icons.map_outlined,
                  teks: tr(
                    'Belum ada jadwal. Buat di Profil > Rencana Perjalanan. Jadwal otomatis tersimpan di perangkat dan bisa dibuka tanpa internet.',
                    'No schedules yet. Create one in Profile > Trip Plans. Schedules are saved on this device automatically and open without internet.',
                  ),
                )
              else
                for (final r in daftarJadwal) ...[
                  _KartuJadwal(rencana: r),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 12),

              _Judul(tr('Pilih untuk Diunduh', 'Choose to Download'), null),
              if (!online)
                _Kosong(
                  ikon: Icons.wifi_off_rounded,
                  teks: tr(
                    'Anda sedang offline. Daftar ini muncul lagi saat internet tersambung.',
                    'You are offline. This list appears again once you are connected.',
                  ),
                )
              else ...[
                _PilihanTiket(
                  data: _pilihanTiket,
                  sedangDisimpan: _tiketSedangDisimpan,
                  onSimpan: _simpanTiket,
                ),
                _PilihanDestinasi(data: _pilihanDestinasi),
              ],
              const SizedBox(height: 16),
              Text(
                tr(
                  'Tips: centang "Ingat saya" saat login supaya akunmu tetap terbuka ketika aplikasi dibuka lagi tanpa internet.',
                  'Tip: tick "Remember me" when logging in so your account stays open when the app is reopened without internet.',
                ),
                style: AppTeks.kecil,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kartu paling atas: status, sinkron terakhir, ukuran, Perbarui Data.
class _KartuStatus extends StatelessWidget {
  const _KartuStatus({required this.online, required this.onPerbarui});

  final bool online;
  final VoidCallback onPerbarui;

  @override
  Widget build(BuildContext context) {
    final repo = OfflineRepository.instance;
    final sinkron = repo.terakhirSinkron;
    return KartuPutih(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: online
                    ? AppColors.suksesMuda
                    : AppColors.bahayaMuda,
                child: Icon(
                  online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  color: online ? AppColors.sukses : AppColors.bahaya,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      online
                          ? tr('Koneksi tersedia', 'Connection available')
                          : tr('Anda Sedang Offline', 'You Are Offline'),
                      style: AppTeks.judulKartu,
                    ),
                    Text(
                      online
                          ? tr(
                              'Data tersimpan bisa diperbarui dari server.',
                              'Saved data can be updated from the server.',
                            )
                          : tr(
                              'Menampilkan data yang tersimpan di perangkat.',
                              'Showing data saved on this device.',
                            ),
                      style: AppTeks.kecil,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          BarisRincian(
            label: tr('Sinkronisasi terakhir', 'Last synced'),
            nilai: sinkron == null
                ? tr('Belum pernah', 'Never')
                : Format.tanggalJam(sinkron),
          ),
          BarisRincian(
            label: tr('Ukuran penyimpanan', 'Storage used'),
            nilai: _ukuran(repo.ukuranByte),
          ),
          const SizedBox(height: 10),
          if (repo.sedangSinkron) ...[
            const LinearProgressIndicator(minHeight: 6),
            const SizedBox(height: 6),
            Text(
              tr('Menyinkronkan data...', 'Syncing data...'),
              style: AppTeks.kecil,
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('tombol-perbarui-offline'),
                onPressed: online && !repo.kosong ? onPerbarui : null,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(tr('Perbarui Data', 'Update Data')),
              ),
            ),
        ],
      ),
    );
  }

  static String _ukuran(int byte) {
    if (byte < 1024) return '$byte B';
    return '${(byte / 1024).toStringAsFixed(1)} KB';
  }
}

class _KartuDestinasi extends StatelessWidget {
  const _KartuDestinasi({
    required this.destinasi,
    required this.jumlahTiket,
    required this.onHapus,
  });

  final DestinasiOffline destinasi;
  final int jumlahTiket;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    final d = destinasi;
    return KartuPutih(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GambarWisata(url: d.fotoUtama, width: 72, height: 72, radius: 12),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.nama, style: AppTeks.judulKartu),
                    _BarisIkon(
                      Icons.location_on_outlined,
                      d.alamat.isEmpty ? d.lokasi : d.alamat,
                    ),
                    _BarisIkon(
                      Icons.schedule_rounded,
                      d.jamOperasional.isEmpty ? '-' : d.jamOperasional,
                    ),
                    _BarisIkon(
                      Icons.event_note_outlined,
                      tr(
                        '${d.rencana.length} pesanan • $jumlahTiket e-tiket',
                        '${d.rencana.length} bookings • $jumlahTiket e-tickets',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              'Diperbarui ${Format.tanggalJam(d.diperbaruiPada)}',
              'Updated ${Format.tanggalJam(d.diperbaruiPada)}',
            ),
            style: AppTeks.kecil,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  key: ValueKey('buka-offline-${d.id}'),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    Rute.infoOffline,
                    arguments: d.id,
                  ),
                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                  label: Text(tr('Buka Informasi', 'Open Info')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: ValueKey('hapus-offline-${d.id}'),
                  onPressed: onHapus,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    textStyle: AppTeks.jakarta(14, tebal: FontWeight.w600),
                    foregroundColor: AppColors.bahaya,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(tr('Hapus Unduhan', 'Delete')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KartuTiket extends StatelessWidget {
  const _KartuTiket({required this.tiket, required this.onHapus});

  final TiketOffline tiket;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    final t = tiket;
    return KartuPutih(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primerMuda,
                child: Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.primer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.destinasi, style: AppTeks.judulKartu),
                    Text(
                      '${t.kode} • ${t.tanggalKunjungan == null ? t.tglKunjung : Format.tanggalPendek(t.tanggalKunjungan!)}',
                      style: AppTeks.kecil,
                    ),
                  ],
                ),
              ),
              LencanaStatusTiket(tiket: t),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              'Status dicek ke server: ${Format.tanggalJam(t.diverifikasiPada)}',
              'Status checked with server: ${Format.tanggalJam(t.diverifikasiPada)}',
            ),
            style: AppTeks.kecil,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  key: ValueKey('buka-tiket-offline-${t.pesananId}'),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    Rute.eTiketOffline,
                    arguments: t.pesananId,
                  ),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: Text(tr('Buka E-Tiket', 'Open E-Ticket')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: ValueKey('hapus-tiket-offline-${t.pesananId}'),
                  onPressed: onHapus,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    textStyle: AppTeks.jakarta(14, tebal: FontWeight.w600),
                    foregroundColor: AppColors.bahaya,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(tr('Hapus', 'Delete')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu jadwal dari fitur Rencana Perjalanan & Anggaran: tanggal, isi tiap
/// hari, dan tombol untuk membuka jadwal lengkapnya (bisa tanpa internet).
class _KartuJadwal extends StatelessWidget {
  const _KartuJadwal({required this.rencana});

  final RencanaPerjalanan rencana;

  @override
  Widget build(BuildContext context) {
    final r = rencana;
    return KartuPutih(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primerMuda,
                child: Icon(Icons.map_outlined, color: AppColors.primer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.judul, style: AppTeks.judulKartu),
                    Text(
                      tr(
                        '${Format.tanggalPendek(r.tanggalMulai)} – ${Format.tanggalPendek(r.tanggalSelesai)} • ${r.jumlahHari} hari • ${r.jumlahOrang} orang',
                        '${Format.tanggalPendek(r.tanggalMulai)} – ${Format.tanggalPendek(r.tanggalSelesai)} • ${r.jumlahHari} days • ${r.jumlahOrang} people',
                      ),
                      style: AppTeks.kecil,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var hari = 1; hari <= r.jumlahHari; hari++)
            _BarisIkon(
              Icons.event_outlined,
              tr(
                'Hari $hari: ${_isiHari(r, hari, 'belum ada destinasi')}',
                'Day $hari: ${_isiHari(r, hari, 'no destinations yet')}',
              ),
            ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            key: ValueKey('buka-jadwal-offline-${r.id}'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pushNamed(
              context,
              Rute.detailRencana,
              arguments: r.id,
            ),
            icon: const Icon(Icons.calendar_month_outlined, size: 18),
            label: Text(tr('Buka Jadwal', 'Open Schedule')),
          ),
        ],
      ),
    );
  }

  static String _isiHari(RencanaPerjalanan r, int hari, String kosong) {
    final isi = r.kunjunganHari(hari);
    return isi.isEmpty ? kosong : isi.map((k) => k.namaWisata).join(', ');
  }
}

/// E-tiket milik pengguna (dari server) yang belum disimpan.
class _PilihanTiket extends StatelessWidget {
  const _PilihanTiket({
    required this.data,
    required this.sedangDisimpan,
    required this.onSimpan,
  });

  final Future<List<PesananServer>>? data;
  final Set<int> sedangDisimpan;
  final ValueChanged<PesananServer> onSimpan;

  @override
  Widget build(BuildContext context) {
    if (data == null) return const SizedBox.shrink();
    return FutureBuilder<List<PesananServer>>(
      future: data,
      builder: (context, hasil) {
        if (hasil.connectionState != ConnectionState.done || hasil.hasError) {
          return const SizedBox.shrink();
        }
        final repo = OfflineRepository.instance;
        final belum = [
          for (final p in hasil.data!)
            if (p.punyaETiket && !repo.tiketTersimpan(p.id)) p,
        ];
        if (belum.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: KartuPutih(
            judul: tr('E-Tiket Saya', 'My E-Tickets'),
            ikonJudul: Icons.confirmation_number_outlined,
            child: Column(
              children: [
                for (final p in belum)
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        p.destinasi,
                        style: AppTeks.jakarta(
                          14,
                          tebal: FontWeight.w700,
                          warna: AppColors.navy,
                        ),
                      ),
                      subtitle: Text(
                        '${p.kode} • ${p.tglKunjung}',
                        style: AppTeks.kecil,
                      ),
                      trailing: sedangDisimpan.contains(p.id)
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : IconButton.filledTonal(
                              key: ValueKey('simpan-tiket-offline-${p.id}'),
                              tooltip: tr('Simpan E-Tiket', 'Save E-Ticket'),
                              onPressed: () => onSimpan(p),
                              icon: const Icon(Icons.download_rounded),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Semua destinasi aktif dari server, dengan tombol unduh di masing-masing.
class _PilihanDestinasi extends StatelessWidget {
  const _PilihanDestinasi({required this.data});

  final Future<List<Wisata>>? data;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Wisata>>(
      future: data,
      builder: (context, hasil) {
        if (hasil.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (hasil.hasError) {
          return _Kosong(
            ikon: Icons.cloud_off_rounded,
            teks: tr(
              'Daftar destinasi gagal dimuat dari server.',
              'The destination list could not be loaded from the server.',
            ),
          );
        }
        return KartuPutih(
          judul: tr('Destinasi Wisata', 'Destinations'),
          ikonJudul: Icons.landscape_outlined,
          child: Column(
            children: [
              for (final w in hasil.data!)
                Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: GambarWisata(
                      url: w.fotoUtama,
                      width: 48,
                      height: 48,
                      radius: 10,
                    ),
                    title: Text(
                      w.nama,
                      style: AppTeks.jakarta(
                        14,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    subtitle: Text(w.lokasi, style: AppTeks.kecil),
                    trailing: TombolUnduhOffline(
                      destinasiId: w.id,
                      ringkas: true,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks, this.jumlah);
  final String teks;
  final int? jumlah;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Flexible(child: Text(teks, style: AppTeks.judulBagian)),
          if (jumlah != null) ...[
            const SizedBox(width: 8),
            Lencana(teks: '$jumlah'),
          ],
        ],
      ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.ikon, required this.teks});
  final IconData ikon;
  final String teks;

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
          Icon(ikon, color: AppColors.pudar),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              teks,
              style: AppTeks.jakarta(13, warna: AppColors.teks),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisIkon extends StatelessWidget {
  const _BarisIkon(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 15, color: AppColors.pudar),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              teks,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTeks.jakarta(12.5, warna: AppColors.teks),
            ),
          ),
        ],
      ),
    );
  }
}
