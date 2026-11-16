import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/wisata.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/salin.dart';
import '../../../widgets/pesan_singkat.dart';
import '../../../utils/bahasa.dart';

/// Kartu "Lokasi & Akses Masuk".
///
/// Peta di dalam kartu adalah GAMBAR ILUSTRASI (garis-garis + penanda),
/// bukan peta sungguhan, karena peta interaktif membutuhkan kunci API.
/// Tombol "Buka di Google Maps" membuka lokasi asli (koordinat) di tab baru.
class PetaLokasi extends StatelessWidget {
  const PetaLokasi({super.key, required this.wisata});

  final Wisata wisata;

  // Kalau koordinat belum diisi admin, tampilkan & cari lewat alamat saja
  // (jangan ke titik 0,0 di tengah laut).
  String get _koordinat => wisata.punyaKoordinat
      ? '${wisata.latitude.toStringAsFixed(4)}, '
            '${wisata.longitude.toStringAsFixed(4)}'
      : wisata.lokasi;

  Uri get _tautanMaps => Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': wisata.punyaKoordinat
        ? '${wisata.latitude},${wisata.longitude}'
        : '${wisata.nama}, ${wisata.alamat}',
  });

  Future<void> _bukaMaps(BuildContext context) async {
    final berhasil = await launchUrl(
      _tautanMaps,
      mode: LaunchMode.externalApplication,
    );
    if (!berhasil && context.mounted) {
      tampilkanPesan(
        context,
        tr('Tidak dapat membuka Google Maps.', 'Unable to open Google Maps.'),
        gagal: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---- Ilustrasi peta ----
        ClipRRect(
          borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
          child: SizedBox(
            height: 150,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CustomPaint(painter: _PolaPeta()),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.putih,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: AppUkuran.bayanganKartu,
                        ),
                        child: Text(
                          wisata.nama,
                          style: AppTeks.jakarta(
                            12,
                            tebal: FontWeight.w700,
                            warna: AppColors.navy,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.location_on,
                        size: 40,
                        color: AppColors.bahaya,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 8,
                  bottom: 6,
                  child: Text(
                    tr(
                      'Ilustrasi, bukan peta asli',
                      'Illustration, not a real map',
                    ),
                    style: AppTeks.inter(10, warna: AppColors.teks),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Baris(Icons.place_outlined, wisata.alamat),
        _Baris(
          Icons.my_location_outlined,
          tr('Koordinat: $_koordinat', 'Coordinates: $_koordinat'),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => _bukaMaps(context),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: Text(tr('Buka di Google Maps', 'Open in Google Maps')),
            ),
            OutlinedButton.icon(
              onPressed: () => salinTeks(
                context,
                '${wisata.nama}\n${wisata.alamat}\n$_koordinat',
                pesan: tr(
                  'Alamat & koordinat disalin',
                  'Address & coordinates copied',
                ),
              ),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: Text(tr('Salin Alamat', 'Copy Address')),
            ),
          ],
        ),
      ],
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 17, color: AppColors.primer),
          const SizedBox(width: 6),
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

/// Menggambar pola sederhana mirip peta: latar hijau-biru + jalan.
class _PolaPeta extends CustomPainter {
  const _PolaPeta();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE5F0E3),
    );
    final air = Paint()..color = const Color(0xFFCFE3F7);
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.2), 60, air);
    final jalan = Paint()
      ..color = AppColors.putih
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke;
    final jalur = Path()
      ..moveTo(0, size.height * 0.7)
      ..quadraticBezierTo(
        size.width * 0.4,
        size.height * 0.4,
        size.width,
        size.height * 0.8,
      );
    canvas.drawPath(jalur, jalan);
    canvas.drawLine(
      Offset(size.width * 0.3, 0),
      Offset(size.width * 0.45, size.height),
      jalan..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
