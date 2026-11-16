import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/favorit_repository.dart';
import '../../data/wisata_repository.dart';
import '../../models/kategori.dart';
import '../../models/wisata.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../utils/nama_kategori.dart';
import '../../utils/salin.dart';
import '../../widgets/chip_pilihan.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/pesan_singkat.dart';
import 'widgets/kartu_favorit.dart';
import '../../utils/bahasa.dart';

/// Tab Favorit: kisi 2 kolom wisata yang diberi tanda hati
/// (design/Favorites.png).
///
/// - Hati ditekan            -> dihapus dari favorit
/// - Kartu ditekan           -> Detail Wisata
/// - "Pesan"                 -> langsung ke halaman Booking
/// - "Tambah"/Empty State    -> tab Jelajah untuk menambah favorit
/// Data dari FavoritRepository (sama dengan tombol hati di halaman lain),
/// jadi status favorit selalu konsisten di semua halaman.
class FavoritScreen extends StatefulWidget {
  const FavoritScreen({
    super.key,
    required this.onBukaJelajah,
    required this.onBukaWisata,
    required this.onFavorit,
  });

  final VoidCallback onBukaJelajah;
  final ValueChanged<Wisata> onBukaWisata;
  final ValueChanged<Wisata> onFavorit;

  @override
  State<FavoritScreen> createState() => _FavoritScreenState();
}

class _FavoritScreenState extends State<FavoritScreen> {
  final _repo = FavoritRepository.instance;
  final _wisataRepo = WisataRepository();
  List<Wisata> _daftar = [];
  Map<int, Kategori> _kategori = {};
  bool _memuat = true;
  String? _galat; // pesan kalau favorit gagal diambil dari server

  /// Nama kategori yang disaring (SAMA dengan label di kartu, misal
  /// "Gunung"); null = semua.
  String? _saringKategori;
  int? _sedangMemesan; // id wisata yang sedang disiapkan untuk Booking

  @override
  void initState() {
    super.initState();
    _repo.addListener(_muat); // muat ulang setiap kali favorit berubah
    _muat();
  }

  @override
  void dispose() {
    _repo.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    final List<Object> hasil;
    try {
      hasil = await Future.wait<Object>([
        _repo.ambilDaftar(),
        _wisataRepo.ambilSemuaKategori(),
      ]);
    } on ApiException catch (e) {
      // Server mati / gagal: daftar yang sudah tampil tetap dibiarkan.
      if (mounted) {
        setState(() {
          _galat = e.pesan;
          _memuat = false;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _galat = null;
      _daftar = hasil[0] as List<Wisata>;
      _kategori = {for (final k in hasil[1] as List<Kategori>) k.id: k};
      // Kategori yang disaring sudah tidak ada -> kembali ke Semua.
      if (_saringKategori != null &&
          !_daftar.any((w) => _namaKategori(w) == _saringKategori)) {
        _saringKategori = null;
      }
      _memuat = false;
    });
  }

  /// Nama kategori yang tampil di label kartu DAN di tombol saring.
  String _namaKategori(Wisata w) => namaKategoriWisata(w, _kategori);

  Future<void> _pesan(Wisata w) async {
    setState(() => _sedangMemesan = w.id);
    final detail = await _wisataRepo.ambilDetailLengkap(w.id);
    if (!mounted) return;
    setState(() => _sedangMemesan = null);
    if (detail == null) {
      tampilkanPesan(
        context,
        tr('Data wisata tidak ditemukan.', 'Attraction data not found.'),
        gagal: true,
      );
      return;
    }
    Navigator.pushNamed(context, Rute.booking, arguments: detail);
  }

  void _bagikan() {
    final teks = StringBuffer(
      tr(
        'Daftar wisata favoritku (Explore Indonesia):\n',
        'My favorite attractions (Explore Indonesia):\n',
      ),
    );
    for (final w in _daftar) {
      teks.writeln(
        tr(
          '• ${w.nama}, ${w.lokasi} (mulai ${Format.rupiah(w.hargaMulai)})',
          '• ${w.nama}, ${w.lokasi} (from ${Format.rupiah(w.hargaMulai)})',
        ),
      );
    }
    salinTeks(
      context,
      teks.toString().trim(),
      pesan: tr(
        'Daftar favorit disalin. Tempel di aplikasi chat.',
        'Favorites list copied. Paste it into a chat app.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_memuat) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _daftar.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.cloud_off_rounded,
        judul: tr('Favorit gagal dimuat', 'Favorites could not be loaded'),
        pesan: _galat!,
        labelTombol: tr('Coba Lagi', 'Try Again'),
        onTombol: () {
          setState(() => _memuat = true);
          _muat();
        },
      );
    }
    if (_daftar.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.favorite_border_rounded,
        judul: tr('Belum ada favorit', 'No favorites yet'),
        pesan: tr(
          'Tekan ikon hati pada kartu atau halaman detail wisata untuk menyimpannya di sini.',
          'Tap the heart icon on a card or attraction page to save it here.',
        ),
        labelTombol: tr('Jelajahi Destinasi', 'Explore Destinations'),
        onTombol: widget.onBukaJelajah,
      );
    }

    // Tombol saring dibuat dari label kategori yang benar-benar ada di
    // kartu favorit, jadi nama tombol = nama label di kartu.
    final namaKategori = {for (final w in _daftar) _namaKategori(w)}.toList()
      ..sort();
    final tampil = _saringKategori == null
        ? _daftar
        : _daftar.where((w) => _namaKategori(w) == _saringKategori).toList();

    return CustomScrollView(
      key: const PageStorageKey('favorit'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppUkuran.tepiHalaman,
            4,
            AppUkuran.tepiHalaman,
            12,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(
                          'Destinasi yang ingin kamu kunjungi',
                          'Places you want to visit',
                        ),
                        style: AppTeks.jakarta(13.5, warna: AppColors.teks),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: widget.onBukaJelajah,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(tr('Tambah', 'Add')),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChipPilihan(
                        label: tr(
                          'Semua (${_daftar.length})',
                          'All (${_daftar.length})',
                        ),
                        dipilih: _saringKategori == null,
                        onTap: () => setState(() => _saringKategori = null),
                      ),
                      for (final nama in namaKategori) ...[
                        const SizedBox(width: 8),
                        ChipPilihan(
                          label: trNama(nama),
                          dipilih: _saringKategori == nama,
                          onTap: () => setState(() => _saringKategori = nama),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppUkuran.tepiHalaman,
          ),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              mainAxisExtent: KartuFavorit.tinggi,
            ),
            delegate: SliverChildBuilderDelegate(childCount: tampil.length, (
              context,
              i,
            ) {
              final w = tampil[i];
              return KartuFavorit(
                wisata: w,
                namaKategori: trNama(_namaKategori(w)),
                onTap: () => widget.onBukaWisata(w),
                onHapusFavorit: () => widget.onFavorit(w),
                onPesan: () => _pesan(w),
                sedangMemuat: _sedangMemesan == w.id,
              );
            }),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppUkuran.tepiHalaman,
            20,
            AppUkuran.tepiHalaman,
            24,
          ),
          sliver: SliverToBoxAdapter(child: _KotakBagikan(onTap: _bagikan)),
        ),
      ],
    );
  }
}

/// "Rencana Liburan Bareng?" -> salin daftar favorit untuk dibagikan.
class _KotakBagikan extends StatelessWidget {
  const _KotakBagikan({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.primer,
            child: Icon(Icons.share_outlined, color: AppColors.putih),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Rencana Liburan Bareng?', 'Planning a Trip Together?'),
                  style: AppTeks.jakarta(
                    14,
                    tebal: FontWeight.w700,
                    warna: AppColors.navy,
                  ),
                ),
                Text(
                  tr(
                    'Salin daftar favorit untuk dikirim ke teman perjalananmu',
                    'Copy your favorites list to send to your travel buddies',
                  ),
                  style: AppTeks.inter(12, warna: AppColors.teks),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              backgroundColor: AppColors.putih,
              shape: const StadiumBorder(),
            ),
            child: Text(tr('Salin', 'Copy')),
          ),
        ],
      ),
    );
  }
}
