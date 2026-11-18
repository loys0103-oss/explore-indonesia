import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../models/pesanan_server.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/pesan_singkat.dart';
import 'widgets/form_ulasan_server.dart';
import 'widgets/rincian_pesanan_server.dart';
import 'widgets/status_server.dart';

/// Detail satu pesanan dari server (Langkah 7 Bagian B).
/// Argumen: [PesananServer] (ditampilkan dulu, lalu diambil ulang dari
/// server supaya statusnya terbaru).
///
/// Alur status:
///   Menunggu Pembayaran --(Saya sudah bayar)--> Menunggu Konfirmasi
///   --(admin: Konfirmasi)--> Dikonfirmasi --(admin: Tandai Selesai)--> Selesai
/// Selama "Menunggu Konfirmasi", halaman ini memeriksa server setiap
/// [intervalPantau], jadi status berubah sendiri saat admin mengonfirmasi.
class DetailPesananServerScreen extends StatefulWidget {
  const DetailPesananServerScreen({super.key});

  /// Seberapa sering status diperiksa saat menunggu admin.
  static Duration intervalPantau = const Duration(seconds: 15);

  @override
  State<DetailPesananServerScreen> createState() =>
      _DetailPesananServerScreenState();
}

class _DetailPesananServerScreenState extends State<DetailPesananServerScreen> {
  final _repo = PesananServerRepository.instance;
  PesananServer? _p;
  bool _memuat = false;
  bool _membayar = false;
  String? _galat;
  Timer? _pantau;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_p == null) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is PesananServer) {
        _p = arg;
        _segarkan();
      }
    }
  }

  @override
  void dispose() {
    _pantau?.cancel();
    super.dispose();
  }

  /// Nyalakan/matikan pemeriksaan berkala sesuai status.
  void _aturPantau() {
    final menunggu = _p?.status == 'Menunggu Konfirmasi';
    if (menunggu && _pantau == null) {
      _pantau = Timer.periodic(
        DetailPesananServerScreen.intervalPantau,
        (_) => _segarkan(diam: true),
      );
    } else if (!menunggu) {
      _pantau?.cancel();
      _pantau = null;
    }
  }

  /// Ambil status terbaru dari server.
  /// [diam] = pemeriksaan otomatis (tanpa tanda memuat).
  Future<void> _segarkan({bool diam = false}) async {
    final p = _p;
    if (p == null || (_memuat && !diam)) return;
    if (!diam) setState(() => _memuat = true);
    try {
      final baru = await _repo.ambil(p.id);
      if (!mounted) return;
      final berubah = baru.status != p.status;
      setState(() {
        _p = baru;
        _galat = null;
      });
      if (berubah && diam) {
        tampilkanPesan(
          context,
          tr(
            'Status pesanan: ${labelStatusServer(baru.status)}',
            'Booking status: ${labelStatusServer(baru.status)}',
          ),
        );
      }
    } on PemesananException catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } finally {
      if (mounted) {
        setState(() => _memuat = false);
        _aturPantau();
      }
    }
  }

  Future<void> _sudahBayar() async {
    final p = _p;
    if (p == null || _membayar) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Sudah membayar?', 'Already paid?')),
        content: Text(
          tr(
            'Pastikan kamu sudah membayar ${Format.rupiah(p.total)} melalui ${p.metode}. Admin akan memeriksa pembayaranmu, lalu mengonfirmasi pesanan.',
            'Make sure you have paid ${Format.rupiah(p.total)} via ${p.metode}. The admin will check your payment and then confirm the booking.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Belum', 'Not yet')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Ya, sudah bayar', 'Yes, I paid')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    setState(() => _membayar = true);
    try {
      final baru = await _repo.sudahBayar(p.id);
      if (!mounted) return;
      setState(() => _p = baru);
      tampilkanPesan(
        context,
        tr(
          'Terima kasih! Pembayaranmu sedang diperiksa admin.',
          'Thank you! The admin is checking your payment.',
        ),
      );
    } on PemesananException catch (e) {
      if (!mounted) return;
      tampilkanPesan(context, e.pesan, gagal: true);
      _segarkan(); // mis. status sudah berubah di server
    } finally {
      if (mounted) {
        setState(() => _membayar = false);
        _aturPantau();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            tr('Data pesanan tidak ditemukan.', 'Booking data not found.'),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Detail Pesanan', 'Booking Details')),
        actions: [
          IconButton(
            tooltip: tr('Segarkan', 'Refresh'),
            onPressed: _memuat ? null : _segarkan,
            icon: _memuat
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: _tombolBawah(p),
      body: RefreshIndicator(
        onRefresh: _segarkan,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppUkuran.tepiHalaman,
            8,
            AppUkuran.tepiHalaman,
            24,
          ),
          children: [
            if (_galat != null) ...[
              Text(
                _galat!,
                style: AppTeks.jakarta(13, warna: AppColors.bahaya),
              ),
              const SizedBox(height: 10),
            ],
            KartuPutih(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.kode,
                          style: AppTeks.jakarta(
                            17,
                            tebal: FontWeight.w800,
                            warna: AppColors.primer,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: tr('Salin kode booking', 'Copy booking code'),
                        onPressed: () => salinTeks(
                          context,
                          p.kode,
                          pesan: tr(
                            'Kode booking disalin.',
                            'Booking code copied.',
                          ),
                        ),
                        icon: const Icon(Icons.copy, size: 18),
                      ),
                    ],
                  ),
                  LencanaStatusServer(p.status),
                  const SizedBox(height: 12),
                  _LangkahStatus(status: p.status),
                  const SizedBox(height: 12),
                  Text(
                    _keterangan(p),
                    style: AppTeks.jakarta(13.5, warna: AppColors.teks),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (p.status == 'Selesai') ...[
              _KartuUlasan(pesanan: p, onTulis: _tulisUlasan),
              const SizedBox(height: 14),
            ],
            RincianPesananServer(pesanan: p),
          ],
        ),
      ),
    );
  }

  /// Tombol di bawah layar, sesuai status:
  /// Menunggu Pembayaran -> "Saya sudah bayar";
  /// Dikonfirmasi / Selesai -> "Lihat E-Tiket".
  Widget? _tombolBawah(PesananServer p) {
    final Widget tombol;
    if (p.status == 'Menunggu Pembayaran') {
      tombol = FilledButton.icon(
        onPressed: _membayar ? null : _sudahBayar,
        icon: _membayar
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.check_circle_outline),
        label: Text(tr('Saya sudah bayar', 'I have paid')),
      );
    } else if (p.punyaETiket) {
      tombol = FilledButton.icon(
        onPressed: () =>
            Navigator.pushNamed(context, Rute.eTiketServer, arguments: p),
        icon: const Icon(Icons.qr_code_2),
        label: Text(tr('Lihat E-Tiket', 'View E-Ticket')),
      );
    } else {
      return null;
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          8,
          AppUkuran.tepiHalaman,
          12,
        ),
        child: tombol,
      ),
    );
  }

  Future<void> _tulisUlasan() async {
    final p = _p;
    if (p == null) return;
    final baru = await bukaFormUlasan(context, p);
    if (baru == null || !mounted) return;
    setState(() => _p = baru);
    tampilkanPesan(
      context,
      tr(
        'Terima kasih! Ulasanmu akan tampil setelah ditinjau admin.',
        'Thank you! Your review will appear after the admin checks it.',
      ),
    );
  }

  String _keterangan(PesananServer p) => switch (p.status) {
    'Menunggu Pembayaran' => tr(
      'Bayar ${Format.rupiah(p.total)} melalui ${p.metode}, lalu tekan "Saya sudah bayar".',
      'Pay ${Format.rupiah(p.total)} via ${p.metode}, then tap "I have paid".',
    ),
    'Menunggu Konfirmasi' => tr(
      'Pembayaranmu sedang diperiksa admin. Halaman ini memeriksa status secara otomatis.',
      'The admin is checking your payment. This page checks the status automatically.',
    ),
    'Dikonfirmasi' => tr(
      'Pembayaran sudah dikonfirmasi admin. E-tiketmu sudah terbit: tunjukkan kode booking di pintu masuk.',
      'Payment confirmed by the admin. Your e-ticket is ready: show the booking code at the entrance.',
    ),
    'Selesai' => tr(
      'Kunjungan selesai. Terima kasih sudah berwisata bersama Explore Indonesia!',
      'Visit completed. Thank you for travelling with Explore Indonesia!',
    ),
    'Dibatalkan' => tr(
      'Pesanan ini dibatalkan. Hubungi Pusat Bantuan kalau kamu sudah membayar.',
      'This booking was cancelled. Contact the Help Center if you already paid.',
    ),
    'Gagal' => tr(
      'Pesanan ini gagal. Silakan buat pesanan baru.',
      'This booking failed. Please make a new booking.',
    ),
    _ => '',
  };
}

/// Bagian ulasan untuk pesanan Selesai: tombol "Tulis Ulasan", atau
/// ulasan yang sudah dikirim beserta statusnya.
class _KartuUlasan extends StatelessWidget {
  const _KartuUlasan({required this.pesanan, required this.onTulis});
  final PesananServer pesanan;
  final VoidCallback onTulis;

  @override
  Widget build(BuildContext context) {
    final u = pesanan.ulasan;
    if (u == null) {
      return KartuPutih(
        judul: tr('Bagaimana kunjunganmu?', 'How was your visit?'),
        ikonJudul: Icons.rate_review_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(
                'Bagikan pengalamanmu di ${pesanan.destinasi} untuk membantu wisatawan lain.',
                'Share your experience at ${pesanan.destinasi} to help other travellers.',
              ),
              style: AppTeks.jakarta(13.5, warna: AppColors.teks),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onTulis,
              icon: const Icon(Icons.star_outline_rounded),
              label: Text(tr('Tulis Ulasan', 'Write a Review')),
            ),
          ],
        ),
      );
    }
    return KartuPutih(
      judul: tr('Ulasanmu', 'Your Review'),
      ikonJudul: Icons.rate_review_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= u.rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 20,
                  color: AppColors.bintang,
                ),
              const SizedBox(width: 8),
              // Expanded: tanggal panjang tidak keluar dari kartu di HP sempit.
              Expanded(
                child: Text(
                  Format.tanggal(u.tanggal),
                  style: AppTeks.kecil,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(u.komentar, style: AppTeks.jakarta(13.5, warna: AppColors.navy)),
          const SizedBox(height: 8),
          Text(
            u.tampil
                ? tr(
                    'Sudah tampil di halaman destinasi.',
                    'Shown on the destination page.',
                  )
                : tr(
                    'Menunggu ditinjau admin sebelum tampil di halaman destinasi.',
                    'Waiting for the admin to check it before it appears on the destination page.',
                  ),
            style: AppTeks.jakarta(
              12.5,
              warna: u.tampil ? AppColors.sukses : AppColors.aksenTua,
            ),
          ),
        ],
      ),
    );
  }
}

/// Empat langkah status: Dibuat -> Dibayar -> Dikonfirmasi -> Selesai.
class _LangkahStatus extends StatelessWidget {
  const _LangkahStatus({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final selesaiSampai = switch (status) {
      'Menunggu Pembayaran' => 0,
      'Menunggu Konfirmasi' => 1,
      'Dikonfirmasi' => 2,
      'Selesai' => 3,
      _ => -1, // Dibatalkan / Gagal
    };
    final langkah = [
      tr('Dibuat', 'Placed'),
      tr('Dibayar', 'Paid'),
      tr('Dikonfirmasi', 'Confirmed'),
      tr('Selesai', 'Completed'),
    ];
    return Row(
      children: [
        for (var i = 0; i < langkah.length; i++)
          Expanded(
            child: Column(
              children: [
                Icon(
                  i <= selesaiSampai
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 22,
                  color: i <= selesaiSampai
                      ? AppColors.sukses
                      : AppColors.garis,
                ),
                const SizedBox(height: 4),
                Text(
                  langkah[i],
                  textAlign: TextAlign.center,
                  style: AppTeks.inter(
                    11,
                    warna: i <= selesaiSampai
                        ? AppColors.navy
                        : AppColors.pudar,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
