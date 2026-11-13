import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../models/metode_pembayaran.dart';
import '../../theme/app_colors.dart';
import '../../models/pemesanan.dart';
import '../../models/status.dart';
import '../../rute.dart';
import '../../theme/app_ukuran.dart';
import '../../widgets/pesan_singkat.dart';
import '../utama/utama_screen.dart';
import 'widgets/tampilan_berhasil.dart';
import 'widgets/tampilan_gagal.dart';
import 'widgets/tampilan_menunggu.dart';
import '../../utils/bahasa.dart';

/// Halaman Status Pembayaran. Dibuka dengan argumen id pemesanan (int).
///
/// Tampilan dipilih OTOMATIS dari status pembayaran terakhir di repository:
/// - menunggu                -> instruksi bayar + hitung mundur
///                              (design/Instruksi Pembayaran BCA VA.png)
/// - berhasil                -> Pembayaran Berhasil + tombol Lihat E-Tiket
///                              (design/Pembayaran Berhasil - E-Tiket Diterbitkan.png)
/// - gagal / kedaluwarsa     -> Pembayaran Gagal + tombol Coba Lagi
///                              (design/Pembayaran Gagal - Tiket Manado Bunaken.png)
///
/// Halaman ini TIDAK pernah memutuskan "lunas" sendiri; ia hanya
/// menampilkan status yang tersimpan di repository.
class StatusPembayaranScreen extends StatefulWidget {
  const StatusPembayaranScreen({super.key});

  @override
  State<StatusPembayaranScreen> createState() => _StatusPembayaranScreenState();
}

class _StatusPembayaranScreenState extends State<StatusPembayaranScreen> {
  final _repo = PemesananRepository.instance;
  bool _memuat = false;

  int? get _idPesanan {
    final a = ModalRoute.of(context)?.settings.arguments;
    return a is int ? a : null;
  }

  /// Jalankan aksi ke repository dengan penanda memuat + pesan error.
  Future<void> _jalankan(Future<void> Function() aksi) async {
    if (_memuat) return;
    setState(() => _memuat = true);
    try {
      await aksi();
    } on PemesananException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  /// "Cek Status Pembayaran". Untuk metode online, karena belum ada
  /// payment gateway, pengguna memilih HASIL SIMULASI sendiri.
  Future<void> _cekStatus(Pemesanan p, MetodePembayaran metode) async {
    if (metode.diLokasi) {
      await _jalankan(() async {
        await _repo.periksaStatus(p.id);
        if (mounted) {
          tampilkanPesan(
            context,
            tr(
              'Belum ada konfirmasi dari petugas loket. Status: Menunggu Pembayaran.',
              'No confirmation from the ticket counter yet. Status: Awaiting Payment.',
            ),
          );
        }
      });
      return;
    }
    final pilihan = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => const LembarHasilSimulasi(),
    );
    if (pilihan == null) return;
    await _jalankan(() async {
      if (pilihan == 'menunggu') {
        await _repo.periksaStatus(p.id);
        if (mounted) {
          tampilkanPesan(
            context,
            tr(
              'Pembayaran belum diterima. Coba lagi nanti.',
              'Payment not received yet. Please try again later.',
            ),
          );
        }
      } else {
        await _repo.simulasikanHasil(p.id, berhasil: pilihan == 'berhasil');
      }
    });
  }

  void _konfirmasiPetugas(Pemesanan p) =>
      _jalankan(() => _repo.simulasikanKonfirmasiPetugas(p.id));

  void _cobaLagi(Pemesanan p) => Navigator.pushReplacementNamed(
    context,
    Rute.metodeBayar,
    arguments: p.id,
  );

  void _keBeranda() =>
      UtamaScreen.kembaliKeTab(context, UtamaScreen.tabBeranda);

  @override
  Widget build(BuildContext context) {
    final id = _idPesanan;
    final pesanan = id == null ? null : _repo.ambilPemesanan(id);
    final bayar = id == null ? null : _repo.pembayaranTerakhir(id);
    final metode = bayar == null ? null : _repo.metodeDariKode(bayar.metode);
    if (pesanan == null || bayar == null || metode == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            tr('Data pembayaran tidak ditemukan.', 'Payment data not found.'),
          ),
        ),
      );
    }

    final Widget isi;
    final String judul;
    switch (bayar.status) {
      case StatusPembayaran.menunggu:
        judul = tr('Menunggu Pembayaran', 'Awaiting Payment');
        isi = TampilanMenunggu(
          pesanan: pesanan,
          pembayaran: bayar,
          metode: metode,
          sedangMemuat: _memuat,
          onCekStatus: () => _cekStatus(pesanan, metode),
          onKonfirmasiPetugas: () => _konfirmasiPetugas(pesanan),
          onGantiMetode: () => _cobaLagi(pesanan),
          onBayarNanti: () {
            tampilkanPesan(
              context,
              tr(
                'Pesanan tersimpan di tab Pesanan.',
                'Booking saved in the Bookings tab.',
              ),
            );
            // Sesuai label tombol: buka tab Pesanan Saya.
            UtamaScreen.kembaliKeTab(context, UtamaScreen.tabPesanan);
          },
          // Saat hitung mundur habis, gambar ulang -> repository mengubah
          // status menjadi kedaluwarsa -> tampilan Gagal.
          onWaktuHabis: () => setState(() {}),
        );
      case StatusPembayaran.berhasil:
        judul = tr('Pembayaran Berhasil', 'Payment Successful');
        isi = TampilanBerhasil(
          pesanan: pesanan,
          pembayaran: bayar,
          metode: metode,
          onLihatETiket: () =>
              Navigator.pushNamed(context, Rute.eTiket, arguments: pesanan.id),
          onKeBeranda: _keBeranda,
        );
      case StatusPembayaran.gagal:
      case StatusPembayaran.kedaluwarsa:
        judul = tr('Pembayaran Tiket', 'Ticket Payment');
        isi = TampilanGagal(
          pesanan: pesanan,
          pembayaran: bayar,
          metode: metode,
          onCobaLagi: () => _cobaLagi(pesanan),
          onKeBeranda: _keBeranda,
        );
    }

    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      // key = status: saat status berubah (misal menunggu -> berhasil),
      // daftar dibuat ulang sehingga posisi gulir kembali ke atas.
      body: ListView(
        key: ValueKey(bayar.status),
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          28,
        ),
        children: [isi],
      ),
    );
  }
}

/// Lembar pilihan hasil SIMULASI (pengganti jawaban payment gateway).
class LembarHasilSimulasi extends StatelessWidget {
  const LembarHasilSimulasi({super.key});

  @override
  Widget build(BuildContext context) {
    Widget pilihan(String kode, IconData ikon, Color warna, String teks) =>
        ListTile(
          leading: Icon(ikon, color: warna),
          title: Text(teks),
          onTap: () => Navigator.pop(context, kode),
        );
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              tr(
                'MODE SIMULASI: belum ada payment gateway. Pilih hasil pembayaran yang ingin dicoba.',
                'SIMULATION MODE: no payment gateway yet. Choose the payment result you want to try.',
              ),
              textAlign: TextAlign.center,
            ),
          ),
          pilihan(
            'berhasil',
            Icons.check_circle_outline,
            AppColors.sukses,
            tr(
              'Simulasikan: Pembayaran berhasil',
              'Simulate: Payment successful',
            ),
          ),
          pilihan(
            'gagal',
            Icons.cancel_outlined,
            AppColors.bahaya,
            tr('Simulasikan: Pembayaran gagal', 'Simulate: Payment failed'),
          ),
          pilihan(
            'menunggu',
            Icons.hourglass_empty_rounded,
            AppColors.aksenTua,
            tr(
              'Simulasikan: Belum dibayar (tetap menunggu)',
              'Simulate: Not paid yet (keep waiting)',
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
