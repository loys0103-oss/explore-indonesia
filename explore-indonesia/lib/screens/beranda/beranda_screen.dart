import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../data/favorit_repository.dart';
import '../../data/wisata_repository.dart';
import '../../models/filter_wisata.dart';
import '../../models/kategori.dart';
import '../../models/wisata.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/nama_kategori.dart';
import '../../widgets/chip_pilihan.dart';
import '../../widgets/judul_bagian.dart';
import '../../widgets/kartu_wisata.dart';
import '../../widgets/kartu_wisata_lebar.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/kotak_pencarian.dart';
import 'widgets/banner_sorotan.dart';
import 'widgets/kartu_ramah_lingkungan.dart';
import 'widgets/kisi_kategori.dart';
import '../../utils/bahasa.dart';

/// Membuka tab Jelajah dengan saringan tertentu.
typedef BukaJelajah = void Function(FilterWisata filter, {bool fokus});

/// Tab Beranda (design/home.png).
///
/// Isi dari atas ke bawah:
/// salam -> pencarian -> banner (bisa digeser) -> kategori -> destinasi
/// populer -> rekomendasi (bisa dipilih per kategori) -> wisata terbaru
/// -> kartu wisata ramah lingkungan.
///
/// Semua data diambil dari WisataRepository (bukan ditulis di sini),
/// jadi nanti cukup repository yang diganti dengan API Laravel.
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({
    super.key,
    required this.onBukaJelajah,
    required this.onBukaWisata,
    required this.onFavorit,
    required this.onBukaTips,
  });

  final BukaJelajah onBukaJelajah;
  final ValueChanged<Wisata> onBukaWisata;
  final ValueChanged<Wisata> onFavorit;
  final VoidCallback onBukaTips;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final _repo = WisataRepository();

  bool _memuat = true;
  bool _gagal = false;
  String? _pesanGagal; // pesan dari server (mis. "Tidak bisa terhubung ke server")
  List<Wisata> _sorotan = [];
  List<PintasanKategori> _pintasan = [];
  List<Wisata> _populer = [];
  List<Wisata> _terbaru = [];
  List<Kategori> _kategoriUtama = [];
  Map<int, Kategori> _petaKategori = {};

  // Bagian "Rekomendasi Untukmu": null = semua kategori.
  int? _kategoriRekomendasi;
  List<Wisata> _rekomendasi = [];

  static const _jumlahRekomendasi = 3;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _gagal = false;
    });
    try {
      // Ambil beberapa data sekaligus (bersamaan), supaya lebih cepat.
      final hasil = await Future.wait([
        _repo.ambilSorotan(),
        _repo.ambilPintasanKategori(),
        _repo.ambilPopuler(),
        _repo.ambilTerbaru(),
        _repo.ambilSemuaKategori(),
        _repo.cari(
          FilterWisata(
            kategoriId: _kategoriRekomendasi,
            urutan: UrutanWisata.ratingTertinggi,
          ),
        ),
      ]);
      if (!mounted) return;
      final semuaKategori = hasil[4] as List<Kategori>;
      setState(() {
        _sorotan = hasil[0] as List<Wisata>;
        _pintasan = hasil[1] as List<PintasanKategori>;
        _populer = hasil[2] as List<Wisata>;
        _terbaru = hasil[3] as List<Wisata>;
        _petaKategori = petaKategori(semuaKategori);
        // Kuliner berisi tempat makan, bukan tempat wisata -> tidak ikut.
        _kategoriUtama = semuaKategori
            .where((k) => !k.adalahSubkategori && k.slug != 'kuliner')
            .toList();
        _rekomendasi = (hasil[5] as List<Wisata>)
            .take(_jumlahRekomendasi)
            .toList();
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _gagal = true;
        _pesanGagal = e is ApiException ? e.pesan : null;
      });
    }
  }

  Future<void> _pilihKategoriRekomendasi(int? kategoriId) async {
    setState(() => _kategoriRekomendasi = kategoriId);
    final daftar = await _repo.cari(
      FilterWisata(
        kategoriId: kategoriId,
        urutan: UrutanWisata.ratingTertinggi,
      ),
    );
    // Abaikan hasil lama kalau pengguna sudah memilih kategori lain.
    if (!mounted || _kategoriRekomendasi != kategoriId) return;
    setState(() => _rekomendasi = daftar.take(_jumlahRekomendasi).toList());
  }

  void _cari(String kataKunci) {
    if (kataKunci.trim().isEmpty) return;
    widget.onBukaJelajah(FilterWisata(kataKunci: kataKunci.trim()));
  }

  @override
  Widget build(BuildContext context) {
    if (_memuat) return const Center(child: CircularProgressIndicator());
    if (_gagal) {
      return KeadaanKosong(
        ikon: Icons.wifi_off_rounded,
        judul: tr('Gagal memuat data', 'Failed to load data'),
        pesan:
            _pesanGagal ??
            tr(
              'Periksa koneksi internetmu, lalu coba lagi.',
              'Check your internet connection, then try again.',
            ),
        labelTombol: tr('Coba Lagi', 'Try Again'),
        onTombol: () {
          WisataRepository.muatUlang(); // ambil baru dari server
          _muat();
        },
      );
    }

    final nama =
        AuthRepository.instance.penggunaAktif?.nama ??
        tr('Penjelajah', 'Explorer');
    final namaDepan = nama.split(' ').first;
    final favorit = FavoritRepository.instance;

    // ListenableBuilder: digambar ulang setiap kali daftar favorit berubah,
    // supaya ikon hati selalu sama di semua halaman.
    return ListenableBuilder(
      listenable: favorit,
      builder: (context, _) => RefreshIndicator(
        onRefresh: _muat,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppUkuran.tepiHalaman,
            8,
            AppUkuran.tepiHalaman,
            24,
          ),
          children: [
            // ---- Salam ----
            Text(
              tr('Halo, $namaDepan! 👋', 'Hi, $namaDepan! 👋'),
              style: AppTeks.judulHalaman,
            ),
            const SizedBox(height: 2),
            Text(
              tr(
                'Mau liburan ke mana hari ini?',
                'Where do you want to go today?',
              ),
              style: AppTeks.jakarta(14.5, warna: AppColors.teks),
            ),
            const SizedBox(height: 16),

            // ---- Pencarian: tekan Enter untuk mencari di Jelajah ----
            KotakPencarian(
              hint: tr(
                'Cari destinasi impianmu',
                'Search your dream destination',
              ),
              onSubmitted: _cari,
              onFilter: () => widget.onBukaJelajah(const FilterWisata()),
            ),
            const SizedBox(height: 18),

            // ---- Banner sorotan ----
            if (_sorotan.isNotEmpty) ...[
              BannerSorotan(daftar: _sorotan, onBuka: widget.onBukaWisata),
              const SizedBox(height: 20),
            ],

            // ---- Kategori wisata ----
            JudulBagian(
              judul: tr('Kategori Wisata', 'Categories'),
              teksAksi: tr('Lihat Semua', 'See All'),
              onAksi: () => widget.onBukaJelajah(const FilterWisata()),
            ),
            const SizedBox(height: 12),
            KisiKategori(
              daftar: _pintasan,
              onPilih: (k) => widget.onBukaJelajah(k.filter),
            ),
            const SizedBox(height: 28),

            // ---- Destinasi populer ----
            JudulBagian(
              judul: tr('Destinasi Populer', 'Popular Destinations'),
              subjudul: tr(
                'Tempat paling dicari wisatawan',
                'Most searched by travelers',
              ),
              teksAksi: tr('Lihat Semua', 'See All'),
              onAksi: () => widget.onBukaJelajah(const FilterWisata()),
            ),
            const SizedBox(height: 12),
            _DeretanKartu(
              daftar: _populer,
              onBuka: widget.onBukaWisata,
              onFavorit: widget.onFavorit,
            ),
            const SizedBox(height: 16),

            // ---- Rekomendasi (bisa dipilih per kategori) ----
            JudulBagian(
              judul: tr('Rekomendasi Untukmu', 'Recommended for You'),
              subjudul: tr(
                'Rating tertinggi sesuai kategori pilihanmu',
                'Top rated in your chosen category',
              ),
              teksAksi: tr('Lihat Semua', 'See All'),
              onAksi: () => widget.onBukaJelajah(
                FilterWisata(
                  kategoriId: _kategoriRekomendasi,
                  urutan: UrutanWisata.ratingTertinggi,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ChipPilihan(
                  label: tr('Semua', 'All'),
                  dipilih: _kategoriRekomendasi == null,
                  onTap: () => _pilihKategoriRekomendasi(null),
                ),
                for (final k in _kategoriUtama)
                  ChipPilihan(
                    label: trNama(k.nama),
                    dipilih: _kategoriRekomendasi == k.id,
                    onTap: () => _pilihKategoriRekomendasi(k.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (final w in _rekomendasi) ...[
              KartuWisataLebar(
                wisata: w,
                namaKategori: namaKategoriWisata(w, _petaKategori),
                favorit: favorit.apakahFavorit(w.id),
                onTap: () => widget.onBukaWisata(w),
                onFavorit: () => widget.onFavorit(w),
              ),
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 12),

            // ---- Wisata terbaru ----
            JudulBagian(
              judul: tr('Wisata Terbaru', 'Newest Attractions'),
              subjudul: tr(
                'Baru ditambahkan di Explore Indonesia',
                'Recently added to Explore Indonesia',
              ),
              teksAksi: tr('Lihat Semua', 'See All'),
              onAksi: () => widget.onBukaJelajah(const FilterWisata()),
            ),
            const SizedBox(height: 12),
            _DeretanKartu(
              daftar: _terbaru,
              onBuka: widget.onBukaWisata,
              onFavorit: widget.onFavorit,
            ),
            const SizedBox(height: 16),

            // ---- Wisata ramah lingkungan ----
            KartuRamahLingkungan(onLihatTips: widget.onBukaTips),
          ],
        ),
      ),
    );
  }
}

/// Deretan KartuWisata (widget Tahap 1) yang bisa digeser ke samping.
class _DeretanKartu extends StatelessWidget {
  const _DeretanKartu({
    required this.daftar,
    required this.onBuka,
    required this.onFavorit,
  });

  final List<Wisata> daftar;
  final ValueChanged<Wisata> onBuka;
  final ValueChanged<Wisata> onFavorit;

  @override
  Widget build(BuildContext context) {
    if (daftar.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          tr('Belum ada destinasi.', 'No destinations yet.'),
          style: AppTeks.kecil,
        ),
      );
    }
    final favorit = FavoritRepository.instance;
    return SizedBox(
      height: 352,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.only(bottom: 12),
        itemCount: daftar.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          final w = daftar[i];
          return Align(
            alignment: Alignment.topCenter,
            child: KartuWisata(
              wisata: w,
              favorit: favorit.apakahFavorit(w.id),
              onTap: () => onBuka(w),
              onFavorit: () => onFavorit(w),
            ),
          );
        },
      ),
    );
  }
}
