import 'package:flutter/material.dart';

import '../../../data/kuliner_repository.dart';
import '../../../models/makanan_khas.dart';
import '../../../rute.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../theme/app_ukuran.dart';
import '../../../utils/bahasa.dart';
import '../../../widgets/chip_pilihan.dart';
import '../../../widgets/gambar_wisata.dart';
import '../../../widgets/keadaan_kosong.dart';
import '../../../widgets/lencana.dart';
import '../../../widgets/tombol_utama.dart';

/// Isi tab Jelajah saat kategori "Kuliner" dipilih: daftar makanan khas
/// daerah dengan saringan kategori. Kata kunci berasal dari kotak pencarian
/// Jelajah (bisa Bahasa Indonesia atau English).
class BagianKuliner extends StatefulWidget {
  const BagianKuliner({
    super.key,
    required this.kataKunci,
    required this.onHapusPencarian,
  });

  final String kataKunci;
  final VoidCallback onHapusPencarian;

  @override
  State<BagianKuliner> createState() => _BagianKulinerState();
}

class _BagianKulinerState extends State<BagianKuliner> {
  final _repo = KulinerRepository();
  KategoriKuliner? _kategori;
  List<MakananKhas>? _hasil; // null = sedang memuat
  int _permintaan = 0; // abaikan jawaban lama kalau ada pencarian baru

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void didUpdateWidget(BagianKuliner lama) {
    super.didUpdateWidget(lama);
    if (lama.kataKunci != widget.kataKunci) _muat();
  }

  Future<void> _muat() async {
    final ke = ++_permintaan;
    setState(() => _hasil = null);
    final hasil = await _repo.cari(
      kataKunci: widget.kataKunci,
      kategori: _kategori,
    );
    if (!mounted || ke != _permintaan) return;
    setState(() => _hasil = hasil);
  }

  void _pilihKategori(KategoriKuliner? k) {
    _kategori = k;
    _muat();
  }

  static String namaKategori(KategoriKuliner k) {
    final (id, en) = KulinerRepository.namaKategori[k]!;
    return tr(id, en);
  }

  void _bukaDetail(MakananKhas m) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.putih,
      builder: (_) => _LembarDetailKuliner(makanan: m),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Makanan Khas Nusantara', 'Indonesian Specialties'),
          style: AppTeks.judulBagian,
        ),
        const SizedBox(height: 2),
        Text(
          tr(
            'Kenali hidangan khas daerah di sekitar destinasi wisata.',
            'Discover regional dishes near tourist destinations.',
          ),
          style: AppTeks.jakarta(13, warna: AppColors.teks),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChipPilihan(
                label: tr('Semua', 'All'),
                kecil: true,
                dipilih: _kategori == null,
                onTap: () => _pilihKategori(null),
              ),
              for (final k in KategoriKuliner.values) ...[
                const SizedBox(width: 8),
                ChipPilihan(
                  label: namaKategori(k),
                  kecil: true,
                  dipilih: _kategori == k,
                  onTap: () => _pilihKategori(k),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (hasil == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (hasil.isEmpty)
          KeadaanKosong(
            ikon: Icons.no_food_outlined,
            judul: tr('Kuliner tidak ditemukan', 'No dishes found'),
            pesan: tr(
              'Tidak ada makanan khas yang cocok dengan pencarian atau '
                  'kategori ini.',
              'No regional dishes match this search or category.',
            ),
            labelTombol: tr('Tampilkan Semua Kuliner', 'Show All Dishes'),
            onTombol: () {
              _kategori = null;
              widget.onHapusPencarian();
              _muat();
            },
          )
        else ...[
          Text(
            tr(
              'Menampilkan ${hasil.length} makanan khas',
              'Showing ${hasil.length} dishes',
            ),
            style: AppTeks.jakarta(13, warna: AppColors.teks),
          ),
          const SizedBox(height: 10),
          for (final m in hasil) ...[
            _KartuMakanan(
              makanan: m,
              namaKategori: namaKategori(m.kategori),
              onTap: () => _bukaDetail(m),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }
}

class _KartuMakanan extends StatelessWidget {
  const _KartuMakanan({
    required this.makanan,
    required this.namaKategori,
    required this.onTap,
  });

  final MakananKhas makanan;
  final String namaKategori;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = makanan;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GambarWisata(
                  url: m.foto,
                  width: 92,
                  height: 92,
                  radius: AppUkuran.sudutSedang,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Lencana(teks: namaKategori),
                      const SizedBox(height: 6),
                      Text(
                        m.nama,
                        style: AppTeks.jakarta(
                          16,
                          tebal: FontWeight.w800,
                          warna: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.place_outlined,
                            size: 14,
                            color: AppColors.primer,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              tr(m.asalDaerah, m.asalDaerahEn ?? m.asalDaerah),
                              style: AppTeks.inter(12, warna: AppColors.teks),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(m.deskripsi, m.deskripsiEn ?? m.deskripsi),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTeks.jakarta(12.5, warna: AppColors.teks),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Detail satu makanan khas (muncul dari bawah layar).
class _LembarDetailKuliner extends StatelessWidget {
  const _LembarDetailKuliner({required this.makanan});
  final MakananKhas makanan;

  @override
  Widget build(BuildContext context) {
    final m = makanan;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            GambarWisata(
              url: m.foto,
              width: double.infinity,
              height: 180,
              radius: AppUkuran.sudutBesar,
            ),
            const SizedBox(height: 14),
            Lencana(teks: _BagianKulinerState.namaKategori(m.kategori)),
            const SizedBox(height: 8),
            Text(m.nama, style: AppTeks.judulBagian),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: AppColors.primer,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${tr('Asal daerah', 'Origin')}: '
                    '${tr(m.asalDaerah, m.asalDaerahEn ?? m.asalDaerah)}',
                    style: AppTeks.jakarta(13.5, warna: AppColors.teks),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              tr(m.deskripsi, m.deskripsiEn ?? m.deskripsi),
              style: AppTeks.isi,
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                'Informasi umum hidangan. Harga dan tempat makan belum '
                    'tersedia.',
                'General dish information. Prices and places to eat are not '
                    'available yet.',
              ),
              style: AppTeks.kecil,
            ),
            if (m.wisataId != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TombolUtama(
                  label: tr(
                    'Lihat Destinasi Terkait',
                    'View Related Destination',
                  ),
                  ikon: Icons.travel_explore_rounded,
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(
                      context,
                      Rute.detail,
                      arguments: m.wisataId,
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
