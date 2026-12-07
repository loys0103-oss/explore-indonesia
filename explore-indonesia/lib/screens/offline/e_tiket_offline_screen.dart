import 'package:flutter/material.dart';

import '../../data/offline_repository.dart';
import '../../models/data_offline.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/indikator_koneksi.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/qr_demo.dart';
import 'lencana_status_tiket.dart';

/// Salinan e-tiket yang tersimpan di perangkat. Argumen: id pesanan (int).
///
/// Tampilannya mengikuti halaman E-Tiket biasa, tetapi isinya dibaca dari
/// penyimpanan lokal sehingga bisa ditunjukkan ke petugas tanpa internet.
/// Status yang tampil = status terakhir dari server (tidak diubah aplikasi).
class ETiketOfflineScreen extends StatelessWidget {
  const ETiketOfflineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final arg = ModalRoute.of(context)?.settings.arguments;
    final id = arg is int ? arg : -1;
    return ListenableBuilder(
      listenable: OfflineRepository.instance,
      builder: (context, _) {
        final t = OfflineRepository.instance.cariTiket(id);
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('E-Tiket Offline', 'Offline E-Ticket')),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12),
                child: Center(child: LencanaKoneksi()),
              ),
            ],
          ),
          body: t == null
              ? KeadaanKosong(
                  ikon: Icons.confirmation_number_outlined,
                  judul: tr('E-tiket tidak ditemukan', 'E-ticket not found'),
                  pesan: tr(
                    'Salinan e-tiket ini tidak ada di perangkat.',
                    'This e-ticket copy is not on this device.',
                  ),
                )
              : _Isi(tiket: t),
        );
      },
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.tiket});
  final TiketOffline tiket;

  @override
  Widget build(BuildContext context) {
    final t = tiket;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppUkuran.tepiHalaman,
        8,
        AppUkuran.tepiHalaman,
        24,
      ),
      children: [
        KartuPutih(
          child: Column(
            children: [
              Text(
                t.destinasi,
                textAlign: TextAlign.center,
                style: AppTeks.jakarta(
                  18,
                  tebal: FontWeight.w800,
                  warna: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              LencanaStatusTiket(tiket: t),
              const SizedBox(height: 16),
              Opacity(
                opacity: t.berlaku ? 1 : 0.35,
                child: QrDemo(isi: t.isiQr),
              ),
              const SizedBox(height: 16),
              Text(
                tr('Kode Booking', 'Booking Code'),
                style: AppTeks.jakarta(12.5, warna: AppColors.pudar),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      t.kode,
                      style: AppTeks.jakarta(
                        22,
                        tebal: FontWeight.w800,
                        warna: AppColors.primer,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: tr('Salin kode booking', 'Copy booking code'),
                    onPressed: () => salinTeks(
                      context,
                      t.kode,
                      pesan: tr(
                        'Kode booking disalin.',
                        'Booking code copied.',
                      ),
                    ),
                    icon: const Icon(Icons.copy, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KartuPutih(
          judul: tr('Detail Kunjungan', 'Visit Details'),
          ikonJudul: Icons.event_available_outlined,
          child: Column(
            children: [
              BarisRincian(
                label: tr('Tanggal', 'Date'),
                nilai: t.tanggalKunjungan == null
                    ? t.tglKunjung
                    : Format.tanggal(t.tanggalKunjungan!),
              ),
              BarisRincian(
                label: tr('Pengunjung', 'Visitors'),
                nilai: tr('${t.jumlah} orang', '${t.jumlah} people'),
              ),
              BarisRincian(label: tr('Atas nama', 'Name'), nilai: t.nama),
              BarisRincian(
                label: tr('Status dari server', 'Server status'),
                nilai: t.status,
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
                Icons.offline_pin_rounded,
                color: AppColors.primer,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(
                    'Salinan offline. Status di atas adalah hasil verifikasi server terakhir (${Format.tanggalJam(t.diverifikasiPada)}). Petugas tetap memverifikasi tiket di lokasi.',
                    'Offline copy. The status above is the last server verification (${Format.tanggalJam(t.diverifikasiPada)}). Staff still verify the ticket on site.',
                  ),
                  style: AppTeks.jakarta(12.5, warna: AppColors.teks),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          t.berlaku
              ? tr(
                  'Tunjukkan kode booking ini kepada petugas di pintu masuk pada hari kunjungan.',
                  'Show this booking code to the staff at the entrance on the visit day.',
                )
              : tr(
                  'E-tiket ini tidak berlaku menurut data server terakhir.',
                  'This e-ticket is not valid according to the last server data.',
                ),
          textAlign: TextAlign.center,
          style: AppTeks.kecil,
        ),
      ],
    );
  }
}
