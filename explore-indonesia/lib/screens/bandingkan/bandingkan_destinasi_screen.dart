import 'package:flutter/material.dart';

import '../../models/kategori.dart';
import '../../models/wisata.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../utils/nama_kategori.dart';
import '../../widgets/gambar_wisata.dart';

/// Membandingkan data yang sama dengan kartu Jelajah, tanpa harga perkiraan baru.
class BandingkanDestinasiScreen extends StatelessWidget {
  BandingkanDestinasiScreen({
    super.key,
    required this.destinasi,
    required this.kategori,
    required this.onBukaWisata,
  }) : assert(destinasi.length == 2),
       assert(destinasi.length != 2 || destinasi[0].id != destinasi[1].id);

  final List<Wisata> destinasi;
  final Map<int, Kategori> kategori;
  final ValueChanged<Wisata> onBukaWisata;

  String _tersedia(String nilai) =>
      nilai.trim().isEmpty ? tr('Belum tersedia', 'Not available') : nilai;

  @override
  Widget build(BuildContext context) {
    final a = destinasi[0];
    final b = destinasi[1];
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Bandingkan Destinasi', 'Compare Destinations')),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              tr('Dua tempat, satu pilihanmu', 'Two places, your choice'),
              style: AppTeks.judulHalaman,
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'Lihat perbedaannya, lalu buka detail destinasi yang paling cocok untukmu.',
                'See the differences, then open the destination that suits you best.',
              ),
              style: AppTeks.isi,
            ),
            const SizedBox(height: 20),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < destinasi.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: _kartu(destinasi[i])),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            _bagian(
              label: tr('Harga tiket per orang', 'Ticket price per person'),
              nilai: [
                for (final w in destinasi)
                  w.hargaMulai == 0
                      ? tr('Gratis', 'Free')
                      : Format.harga(w.hargaMulai),
              ],
              harga: true,
              catatan: [
                if (a.hargaMulai < b.hargaMulai)
                  tr('Harga lebih rendah', 'Lower price')
                else
                  null,
                if (b.hargaMulai < a.hargaMulai)
                  tr('Harga lebih rendah', 'Lower price')
                else
                  null,
              ],
            ),
            _bagian(
              label: tr('Lokasi', 'Location'),
              nilai: [for (final w in destinasi) _tersedia(w.lokasi)],
            ),
            _bagian(
              label: tr('Kategori', 'Category'),
              nilai: [
                for (final w in destinasi)
                  trNama(namaKategoriWisata(w, kategori)),
              ],
            ),
            _bagian(
              label: tr('Rating & ulasan', 'Rating & reviews'),
              nilai: [
                for (final w in destinasi)
                  w.rating > 0
                      ? '${w.rating.toStringAsFixed(1)} / 5'
                      : tr('Belum ada rating', 'Not yet rated'),
              ],
              catatan: [
                for (final w in destinasi)
                  tr(
                    '${Format.angka(w.jumlahUlasan)} ulasan',
                    '${Format.angka(w.jumlahUlasan)} reviews',
                  ),
              ],
            ),
            _bagian(
              label: tr('Jam buka', 'Opening hours'),
              nilai: [for (final w in destinasi) _tersedia(w.jamOperasional)],
            ),
            _bagian(
              label: tr('Alamat', 'Address'),
              nilai: [for (final w in destinasi) _tersedia(w.alamat)],
            ),
            _bagian(
              label: tr('Tentang destinasi', 'About the destination'),
              nilai: [
                for (final w in destinasi)
                  _tersedia(teksData(w.ringkasan, w.ringkasanEn)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              tr(
                'Harga dan informasi mengikuti data destinasi saat dipilih. Periksa kembali detail sebelum memesan.',
                'Prices and information reflect the destination data when selected. Check the details before booking.',
              ),
              style: AppTeks.isi,
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartu(Wisata w) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.putih,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.garis),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          image: true,
          label: w.nama,
          child: ExcludeSemantics(
            child: GambarWisata(url: w.fotoUtama, height: 112),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(w.nama, style: AppTeks.subjudul),
                const SizedBox(height: 12),
                const Spacer(),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => onBukaWisata(w),
                  child: Text(
                    tr('Lihat Detail', 'View Details'),
                    textAlign: TextAlign.center,
                    semanticsLabel: tr(
                      'Lihat detail ${w.nama}',
                      'View ${w.nama} details',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _bagian({
    required String label,
    required List<String> nilai,
    List<String?>? catatan,
    bool harga = false,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: AppColors.putih,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.garis),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Text(label, style: AppTeks.subjudul),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 2; i++)
              Expanded(
                child: Semantics(
                  label: '${destinasi[i].nama}, $label',
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nilai[i],
                          style: harga ? AppTeks.harga : AppTeks.isi,
                        ),
                        if (catatan?[i] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            catatan![i]!,
                            style: AppTeks.jakarta(
                              12,
                              tebal: FontWeight.w600,
                              warna: harga ? AppColors.sukses : AppColors.teks,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
