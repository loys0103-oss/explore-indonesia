import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../models/draf_pemesanan.dart';
import '../../models/pesanan_server.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../widgets/bilah_bawah.dart';
import '../../widgets/catatan_rupiah.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/pesan_singkat.dart';
import 'konfirmasi_server.dart';
import 'widgets/langkah_proses.dart';
import '../../utils/bahasa.dart';

/// Halaman Konfirmasi Pemesanan (design/Konfirmasi Pemesanan.png).
///
/// Menampilkan ulang SEMUA isian dari halaman Booking (tidak bisa diubah
/// di sini). Tombol:
/// - "Ubah Pesanan" -> kembali ke Booking dengan isian tetap utuh.
/// - "Lanjutkan Pembayaran" -> pesanan dibuat di PemesananRepository,
///   lalu pindah ke Pilih Metode Pembayaran.
class KonfirmasiScreen extends StatefulWidget {
  const KonfirmasiScreen({super.key});

  @override
  State<KonfirmasiScreen> createState() => _KonfirmasiScreenState();
}

class _KonfirmasiScreenState extends State<KonfirmasiScreen> {
  bool _memuat = false;

  Future<void> _lanjut(DrafPemesanan draf) async {
    if (_memuat) return; // cegah pesanan terbuat dua kali
    setState(() => _memuat = true);
    try {
      final pesanan = await PemesananRepository.instance.buatPemesanan(draf);
      if (!mounted) return;
      // Detail, Booking, dan Konfirmasi dibuang dari tumpukan supaya
      // tombol kembali tidak membuat pesanan ganda. Tumpukan menjadi:
      // Beranda -> Pilih Metode Pembayaran.
      Navigator.pushNamedAndRemoveUntil(
        context,
        Rute.metodeBayar,
        ModalRoute.withName(Rute.beranda),
        arguments: pesanan.id,
      );
    } on PemesananException catch (e) {
      if (!mounted) return;
      setState(() => _memuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draf = ModalRoute.of(context)?.settings.arguments;
    // Mode server (Langkah 7): metode, promo, dan total dari server.
    if (draf is DrafPesananServer) return KonfirmasiServer(draf: draf);
    if (draf is! DrafPemesanan) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            tr('Data pesanan tidak ditemukan.', 'Booking data not found.'),
          ),
        ),
      );
    }
    final w = draf.wisata;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Konfirmasi Pemesanan', 'Booking Confirmation')),
      ),
      bottomNavigationBar: BilahBawah(
        label: tr('Total Pembayaran', 'Total Payment'),
        nilai: Format.rupiah(draf.total),
        labelTombol: tr('Lanjutkan Pembayaran', 'Continue to Payment'),
        ikonTombol: null,
        sedangMemuat: _memuat,
        onTombol: () => _lanjut(draf),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          24,
        ),
        children: [
          const LangkahProses(aktif: 0),
          const SizedBox(height: 16),
          const CatatanRupiah(),

          // ---- Destinasi & jadwal ----
          KartuPutih(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                GambarWisata(
                  url: w.fotoUtama,
                  width: 92,
                  height: 92,
                  radius: AppUkuran.sudutSedang,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.nama,
                        style: AppTeks.jakarta(
                          17,
                          tebal: FontWeight.w800,
                          warna: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _Info(Icons.location_on_outlined, w.lokasi),
                      _Info(
                        Icons.calendar_month_outlined,
                        Format.tanggal(draf.tanggalKunjungan),
                      ),
                      _Info(Icons.schedule, w.jamOperasional),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Data pemesan ----
          KartuPutih(
            judul: tr('Informasi Pemesan', 'Booker Information'),
            ikonJudul: Icons.badge_outlined,
            aksi: TextButton(
              onPressed: _memuat ? null : () => Navigator.pop(context),
              child: Text(tr('Ubah', 'Edit')),
            ),
            child: Column(
              children: [
                BarisRincian(
                  label: tr('Nama lengkap', 'Full name'),
                  nilai: draf.namaPemesan,
                ),
                BarisRincian(label: 'Email', nilai: draf.emailPemesan),
                BarisRincian(
                  label: tr('Telepon', 'Phone'),
                  nilai: draf.teleponPemesan,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Rincian harga ----
          KartuPutih(
            judul: tr('Rincian Pembayaran', 'Payment Details'),
            ikonJudul: Icons.receipt_long_outlined,
            child: Column(
              children: [
                BarisRincian(
                  label: tr('Jumlah tiket', 'Tickets'),
                  nilai: tr(
                    '${draf.jumlahTiket} tiket',
                    '${draf.jumlahTiket} tickets',
                  ),
                ),
                for (final (t, n) in draf.tiketDipilih)
                  BarisRincian(
                    label:
                        '${n}x ${trNama(t.jenis)} @ ${Format.rupiah(t.harga)}',
                    nilai: Format.rupiah(t.harga * n),
                  ),
                BarisRincian(
                  label: tr('Biaya layanan', 'Service fee'),
                  nilai: draf.biayaLayanan == 0
                      ? tr('Gratis', 'Free')
                      : Format.rupiah(draf.biayaLayanan),
                  warnaNilai: draf.biayaLayanan == 0 ? AppColors.sukses : null,
                ),
                const Divider(height: 20),
                BarisRincian(
                  label: tr('Total Pembayaran', 'Total Payment'),
                  nilai: Format.rupiah(draf.total),
                  tebal: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _memuat ? null : () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
            label: Text(tr('Kembali & Ubah Pesanan', 'Back & Edit Booking')),
          ),
          const SizedBox(height: 10),
          Text(
            tr(
              'Pastikan data sudah benar. Setelah lanjut ke pembayaran, tanggal dan jumlah tiket tidak dapat diubah.',
              'Make sure the details are correct. After continuing to payment, the date and number of tickets cannot be changed.',
            ),
            textAlign: TextAlign.center,
            style: AppTeks.kecil,
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(ikon, size: 15, color: AppColors.primer),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              teks,
              style: AppTeks.jakarta(12.5, warna: AppColors.teks),
            ),
          ),
        ],
      ),
    );
  }
}
