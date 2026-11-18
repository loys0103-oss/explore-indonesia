import 'package:flutter/material.dart';

import '../../../data/pemesanan_repository.dart';
import '../../../data/pesanan_server_repository.dart';
import '../../../models/pesanan_server.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/bahasa.dart';

/// Buka lembar "Tulis Ulasan" untuk pesanan yang Selesai (Langkah 7C).
/// Hasil: pesanan terbaru (dengan ulasan) kalau berhasil, null kalau batal.
Future<PesananServer?> bukaFormUlasan(BuildContext context, PesananServer p) =>
    showModalBottomSheet<PesananServer>(
      context: context,
      isScrollControlled: true, // supaya tidak tertutup keyboard
      showDragHandle: true,
      backgroundColor: AppColors.putih,
      builder: (_) => FormUlasanServer(pesanan: p),
    );

class FormUlasanServer extends StatefulWidget {
  const FormUlasanServer({super.key, required this.pesanan});
  final PesananServer pesanan;

  @override
  State<FormUlasanServer> createState() => _FormUlasanServerState();
}

class _FormUlasanServerState extends State<FormUlasanServer> {
  final _komentar = TextEditingController();
  int _rating = 0; // 0 = belum dipilih
  bool _mengirim = false;
  String? _galat;

  @override
  void dispose() {
    _komentar.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    // Pemeriksaan sederhana di aplikasi; server tetap memeriksa ulang.
    final teks = _komentar.text.trim();
    if (_rating < 1) {
      setState(
        () => _galat = tr(
          'Pilih rating 1 sampai 5 bintang.',
          'Choose a 1 to 5 star rating.',
        ),
      );
      return;
    }
    if (teks.length < 10) {
      setState(
        () => _galat = tr(
          'Ulasan minimal 10 huruf.',
          'The review must be at least 10 characters.',
        ),
      );
      return;
    }
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    try {
      final baru = await PesananServerRepository.instance.kirimUlasan(
        widget.pesanan.id,
        rating: _rating,
        komentar: teks,
      );
      if (mounted) Navigator.pop(context, baru);
    } on PemesananException catch (e) {
      if (mounted) {
        setState(() {
          _mengirim = false;
          _galat = e.pesan;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppUkuran.tepiHalaman,
        0,
        AppUkuran.tepiHalaman,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('Tulis Ulasan', 'Write a Review'),
            style: AppTeks.jakarta(
              18,
              tebal: FontWeight.w800,
              warna: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.pesanan.destinasi,
            style: AppTeks.jakarta(13.5, warna: AppColors.teks),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: tr('$i bintang', '$i stars'),
                  onPressed: _mengirim
                      ? null
                      : () => setState(() => _rating = i),
                  icon: Icon(
                    i <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 36,
                    color: AppColors.bintang,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _komentar,
            enabled: !_mengirim,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: InputDecoration(
              hintText: tr(
                'Ceritakan pengalamanmu (minimal 10 huruf)',
                'Tell us about your experience (at least 10 characters)',
              ),
            ),
          ),
          if (_galat != null) ...[
            Text(_galat!, style: AppTeks.jakarta(13, warna: AppColors.bahaya)),
            const SizedBox(height: 8),
          ],
          Text(
            tr(
              'Ulasan ditinjau admin dulu sebelum tampil di halaman destinasi.',
              'Reviews are checked by the admin before appearing on the destination page.',
            ),
            style: AppTeks.kecil,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _mengirim ? null : _kirim,
            child: _mengirim
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(tr('Kirim Ulasan', 'Send Review')),
          ),
        ],
      ),
    );
  }
}
