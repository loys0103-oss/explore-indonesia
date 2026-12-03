import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/favorit_repository.dart';
import '../../data/wisata_repository.dart';
import '../../models/filter_wisata.dart';
import '../../models/kategori.dart';
import '../../models/wisata.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/nama_kategori.dart';
import '../../widgets/catatan_bahasa_asli.dart';
import '../../widgets/chip_pilihan.dart';
import '../../widgets/kartu_wisata_lebar.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/kotak_pencarian.dart';
import '../bandingkan/bandingkan_destinasi_screen.dart';
import 'widgets/bagian_kuliner.dart';
import 'widgets/lembar_filter.dart';
import '../../utils/bahasa.dart';

/// Tab Jelajah (design/destinasi.png).
///
/// Fitur:
/// - Pencarian nama / lokasi / kategori (tidak membedakan huruf besar-kecil),
///   hasil diperbarui saat mengetik, tombol × untuk menghapus.
/// - Kategori utama: Semua, Alam, Pantai, Kuliner.
/// - Saat Alam dipilih: subkategori Gunung, Air Terjun, Danau, Hutan, Bukit.
/// - Filter lokasi & urutan (populer, rating, harga terendah/tertinggi).
/// - Kartu wisata dengan favorit dan tombol Detail.
///
/// Semua saringan disimpan dalam satu objek [FilterWisata] lalu diserahkan
/// ke WisataRepository.cari(). Halaman ini tidak menyaring data sendiri.
class JelajahScreen extends StatefulWidget {
  const JelajahScreen({
    super.key,
    this.filterAwal = const FilterWisata(),
    this.fokusCari = false,
    required this.onBukaWisata,
    required this.onFavorit,
  });

  final FilterWisata filterAwal;
  final bool fokusCari;
  final ValueChanged<Wisata> onBukaWisata;
  final ValueChanged<Wisata> onFavorit;

  @override
  State<JelajahScreen> createState() => _JelajahScreenState();
}

class _JelajahScreenState extends State<JelajahScreen> {
  final _repo = WisataRepository();
  late final _kataKunci = TextEditingController(
    text: widget.filterAwal.kataKunci,
  );

  late FilterWisata _filter = widget.filterAwal;
  List<Kategori> _kategoriUtama = [];
  List<Kategori> _subkategori = [];
  Map<int, Kategori> _petaKategori = {};
  List<String> _daftarLokasi = [];

  // Pilihan berdasarkan id, tetap ada saat pencarian/kategori berubah.
  final _pilihanBandingkan = <int, Wisata>{};
  bool _modeBandingkan = false;

  void _ubahPilihanBandingkan(Wisata wisata) {
    setState(() {
      if (_pilihanBandingkan.containsKey(wisata.id)) {
        _pilihanBandingkan.remove(wisata.id);
      } else if (_pilihanBandingkan.length < 2) {
        _pilihanBandingkan[wisata.id] = wisata;
      }
    });
  }

  void _selesaiBandingkan() {
    setState(() {
      _modeBandingkan = false;
      _pilihanBandingkan.clear();
    });
  }

  void _bukaPerbandingan() {
    if (_pilihanBandingkan.length != 2) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BandingkanDestinasiScreen(
          destinasi: List.unmodifiable(_pilihanBandingkan.values),
          kategori: Map.unmodifiable(_petaKategori),
          onBukaWisata: widget.onBukaWisata,
        ),
      ),
    );
  }

  List<Wisata> _hasil = [];
  bool _memuat = true;
  String? _pesanGagal; // terisi kalau data gagal diambil dari server
  int _nomorPencarian = 0; // untuk mengabaikan hasil pencarian yang lama
  Timer? _jedaKetik; // tunggu pengguna berhenti mengetik dulu

  @override
  void initState() {
    super.initState();
    _muatPilihan();
    _cari();
  }

  @override
  void dispose() {
    _jedaKetik?.cancel();
    _kataKunci.dispose();
    super.dispose();
  }

  /// Muat daftar kategori dan lokasi (untuk tombol-tombol pilihan).
  Future<void> _muatPilihan() async {
    final List<Object> hasil;
    try {
      hasil = await Future.wait([
        _repo.ambilSemuaKategori(),
        _repo.ambilDaftarLokasi(),
      ]);
    } catch (_) {
      // Pesan gagal sudah ditampilkan oleh _cari(); tombol pilihan dibiarkan
      // kosong dan dimuat lagi saat "Coba Lagi" ditekan.
      return;
    }
    if (!mounted) return;
    final semua = hasil[0] as List<Kategori>;
    setState(() {
      _petaKategori = petaKategori(semua);
      _kategoriUtama = semua.where((k) => !k.adalahSubkategori).toList();
      _daftarLokasi = hasil[1] as List<String>;
      _perbaruiSubkategori();
    });
  }

  /// Subkategori hanya ditampilkan untuk kategori yang memilikinya (Alam).
  void _perbaruiSubkategori() {
    final id = _filter.kategoriId;
    _subkategori = id == null
        ? []
        : _petaKategori.values.where((k) => k.parentId == id).toList();
  }

  Future<void> _cari() async {
    final nomor = ++_nomorPencarian;
    setState(() => _memuat = true);
    try {
      final hasil = await _repo.cari(_filter);
      // Abaikan hasil lama kalau sudah ada pencarian yang lebih baru.
      if (!mounted || nomor != _nomorPencarian) return;
      setState(() {
        _hasil = hasil;
        _memuat = false;
        _pesanGagal = null;
      });
    } catch (e) {
      if (!mounted || nomor != _nomorPencarian) return;
      setState(() {
        _memuat = false;
        _pesanGagal = e is ApiException
            ? e.pesan
            : tr('Terjadi kesalahan.', 'Something went wrong.');
      });
    }
  }

  /// Tombol "Coba Lagi" saat data gagal diambil dari server.
  void _cobaLagi() {
    WisataRepository.muatUlang();
    _muatPilihan();
    _cari();
  }

  void _ubahFilter(FilterWisata baru) {
    setState(() {
      _filter = baru;
      _perbaruiSubkategori();
    });
    _cari();
  }

  void _saatMengetik(String teks) {
    _jedaKetik?.cancel();
    _jedaKetik = Timer(
      const Duration(milliseconds: 300),
      () => _ubahFilter(_filter.copyWith(kataKunci: teks)),
    );
  }

  void _pilihKategori(int? id) => _ubahFilter(
    _filter.copyWith(
      kategoriId: id,
      hapusKategori: id == null,
      hapusSubkategori: true,
    ),
  );

  void _pilihSubkategori(int? id) => _ubahFilter(
    _filter.copyWith(subkategoriId: id, hapusSubkategori: id == null),
  );

  Future<void> _bukaFilter() async {
    final hasil = await LembarFilter.tampilkan(
      context,
      filterAwal: _filter,
      daftarLokasi: _daftarLokasi,
    );
    if (hasil != null) _ubahFilter(hasil);
  }

  void _hapusSemuaSaringan() {
    _kataKunci.clear();
    _ubahFilter(const FilterWisata());
  }

  bool get _kulinerDipilih =>
      _petaKategori[_filter.kategoriId]?.slug == 'kuliner';

  static IconData _ikonKategori(String slug) => switch (slug) {
    'alam' => Icons.forest_outlined,
    'pantai' => Icons.sailing_outlined,
    'kuliner' => Icons.restaurant_rounded,
    _ => Icons.category_outlined,
  };

  @override
  Widget build(BuildContext context) {
    const tepi = AppUkuran.tepiHalaman;

    // CustomScrollView: judul, pencarian, pilihan, dan daftar kartu
    // digulir bersama sebagai satu halaman.
    final daftar = CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(tepi, 4, tepi, 0),
          sliver: SliverList.list(
            children: [
              // ---- Judul ----
              Text(
                tr('Jelajahi Indonesia', 'Explore Indonesia'),
                style: AppTeks.judulHalaman,
              ),
              const SizedBox(height: 2),
              Text(
                tr(
                  'Temukan destinasi alam, pantai, dan kuliner terbaik di seluruh Nusantara.',
                  'Discover the best nature, beach, and food destinations across the archipelago.',
                ),
                style: AppTeks.jakarta(13.5, warna: AppColors.teks),
              ),
              const SizedBox(height: 14),

              if (!_modeBandingkan && !_kulinerDipilih) ...[
                OutlinedButton.icon(
                  key: const ValueKey('mulai-bandingkan'),
                  onPressed: () => setState(() => _modeBandingkan = true),
                  icon: const Icon(Icons.compare_arrows_rounded),
                  label: Text(
                    tr('Bandingkan Destinasi', 'Compare Destinations'),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // ---- Pencarian ----
              KotakPencarian(
                hint: tr(
                  'Cari nama destinasi, kota, atau kategori',
                  'Search destination, city, or category',
                ),
                controller: _kataKunci,
                fokusOtomatis: widget.fokusCari,
                onChanged: _saatMengetik,
                onSubmitted: (t) => _ubahFilter(_filter.copyWith(kataKunci: t)),
                onFilter: _bukaFilter,
                jumlahFilter: _filter.jumlahFilterTambahan,
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),

        // ---- Kategori utama (bisa digeser ke samping) ----
        SliverToBoxAdapter(
          child: _BarisGeser(
            children: [
              ChipPilihan(
                label: tr('Semua', 'All'),
                ikon: Icons.explore_outlined,
                dipilih: _filter.kategoriId == null,
                onTap: () => _pilihKategori(null),
              ),
              for (final k in _kategoriUtama)
                ChipPilihan(
                  label: trNama(k.nama),
                  ikon: _ikonKategori(k.slug),
                  dipilih: _filter.kategoriId == k.id,
                  onTap: () => _pilihKategori(k.id),
                ),
            ],
          ),
        ),

        // ---- Subkategori (hanya untuk Alam) ----
        if (_subkategori.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _BarisGeser(
                children: [
                  ChipPilihan(
                    label: tr('Semua Alam', 'All Nature'),
                    kecil: true,
                    dipilih: _filter.subkategoriId == null,
                    onTap: () => _pilihSubkategori(null),
                  ),
                  for (final s in _subkategori)
                    ChipPilihan(
                      label: trNama(s.nama),
                      kecil: true,
                      dipilih: _filter.subkategoriId == s.id,
                      onTap: () => _pilihSubkategori(s.id),
                    ),
                ],
              ),
            ),
          ),

        // ---- Saringan tambahan yang aktif (bisa dihapus satu per satu) ----
        if (_filter.lokasi != null || _filter.label != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(tepi, 10, tepi, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_filter.lokasi != null)
                    InputChip(
                      label: Text(
                        tr(
                          'Lokasi: ${_filter.lokasi}',
                          'Location: ${_filter.lokasi}',
                        ),
                      ),
                      onDeleted: () =>
                          _ubahFilter(_filter.copyWith(hapusLokasi: true)),
                      deleteButtonTooltipMessage: tr(
                        'Hapus filter lokasi',
                        'Remove location filter',
                      ),
                    ),
                  if (_filter.label != null)
                    InputChip(
                      label: Text(
                        tr(
                          'Tema: ${_filter.label}',
                          'Theme: ${trNama(_filter.label!)}',
                        ),
                      ),
                      onDeleted: () =>
                          _ubahFilter(_filter.copyWith(hapusLabel: true)),
                      deleteButtonTooltipMessage: tr(
                        'Hapus filter tema',
                        'Remove theme filter',
                      ),
                    ),
                ],
              ),
            ),
          ),

        ..._isi(tepi),
      ],
    );
    return Column(
      children: [
        Expanded(child: daftar),
        if (_modeBandingkan) _bilahBandingkan(),
      ],
    );
  }

  Widget _bilahBandingkan() => Container(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    decoration: const BoxDecoration(
      color: AppColors.putih,
      border: Border(top: BorderSide(color: AppColors.garis)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  tr(
                    '${_pilihanBandingkan.length}/2 destinasi dipilih',
                    '${_pilihanBandingkan.length}/2 destinations selected',
                  ),
                  style: AppTeks.subjudul,
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('batal-bandingkan'),
              onPressed: _selesaiBandingkan,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(tr('Batal', 'Cancel')),
            ),
          ],
        ),
        if (_pilihanBandingkan.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final w in _pilihanBandingkan.values)
                InputChip(
                  selected: true,
                  onSelected: (_) => _ubahPilihanBandingkan(w),
                  label: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(w.nama, overflow: TextOverflow.ellipsis),
                  ),
                  onDeleted: () => _ubahPilihanBandingkan(w),
                  deleteButtonTooltipMessage: tr(
                    'Hapus ${w.nama}',
                    'Remove ${w.nama}',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Text(
          _pilihanBandingkan.length == 2
              ? tr(
                  'Hapus satu pilihan jika ingin mengganti destinasi.',
                  'Remove a selection to choose another destination.',
                )
              : tr(
                  'Centang dua destinasi pada daftar untuk membandingkan.',
                  'Select two destinations from the list to compare.',
                ),
          style: AppTeks.jakarta(12),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          key: const ValueKey('lihat-perbandingan'),
          onPressed: _pilihanBandingkan.length == 2 ? _bukaPerbandingan : null,
          icon: const Icon(Icons.compare_arrows_rounded),
          label: Text(tr('Lihat Perbandingan', 'View Comparison')),
        ),
      ],
    ),
  );

  /// Bagian daftar hasil (berupa beberapa "sliver").
  List<Widget> _isi(double tepi) {
    if (_kulinerDipilih) {
      // Kategori Kuliner: daftar makanan khas (bukan daftar destinasi).
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(tepi, 4, tepi, 24),
          sliver: SliverToBoxAdapter(
            child: BagianKuliner(
              kataKunci: _filter.kataKunci,
              onHapusPencarian: () {
                _kataKunci.clear();
                _ubahFilter(_filter.copyWith(kataKunci: ''));
              },
            ),
          ),
        ),
      ];
    }
    if (_memuat && _hasil.isEmpty) {
      return [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_pesanGagal != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: KeadaanKosong(
            ikon: Icons.wifi_off_rounded,
            judul: tr('Gagal memuat data', 'Failed to load data'),
            pesan: _pesanGagal!,
            labelTombol: tr('Coba Lagi', 'Try Again'),
            onTombol: _cobaLagi,
          ),
        ),
      ];
    }
    if (_hasil.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: KeadaanKosong(
            ikon: Icons.search_off_rounded,
            judul: tr('Destinasi tidak ditemukan', 'No destinations found'),
            pesan: tr(
              'Tidak ada destinasi yang cocok. Coba kata kunci lain, misalnya "pantai" atau "Jawa".',
              'No matching destinations. Try another keyword, for example "pantai" or "Jawa".',
            ),
            labelTombol: tr('Hapus Semua Saringan', 'Clear All Filters'),
            onTombol: _hapusSemuaSaringan,
          ),
        ),
      ];
    }

    final favorit = FavoritRepository.instance;
    return [
      // ---- "Menampilkan N destinasi" + menu urutkan ----
      SliverPadding(
        padding: EdgeInsets.fromLTRB(tepi, 14, tepi, 8),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr(
                    'Menampilkan ${_hasil.length} destinasi',
                    'Showing ${_hasil.length} destinations',
                  ),
                  style: AppTeks.jakarta(
                    14,
                    tebal: FontWeight.w700,
                    warna: AppColors.navy,
                  ),
                ),
              ),
              _MenuUrutkan(
                urutan: _filter.urutan,
                onPilih: (u) => _ubahFilter(_filter.copyWith(urutan: u)),
              ),
            ],
          ),
        ),
      ),
      // English + deskripsi tanpa terjemahan dari server -> catatan.
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: tepi),
        sliver: SliverToBoxAdapter(
          child: CatatanBahasaAsli(
            tampil: tanpaTerjemahan([for (final w in _hasil) w.deskripsiEn]),
            teks:
                'Destination descriptions are shown in their original '
                'language (Indonesian) until English versions are available '
                'from the server.',
          ),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(tepi, 0, tepi, 24),
        sliver: ListenableBuilder(
          listenable: favorit,
          builder: (context, _) => SliverList.separated(
            itemCount: _hasil.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, i) {
              final w = _hasil[i];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_modeBandingkan)
                    CheckboxListTile(
                      key: ValueKey('pilih-bandingkan-${w.id}'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        tr('Bandingkan ${w.nama}', 'Compare ${w.nama}'),
                      ),
                      value: _pilihanBandingkan.containsKey(w.id),
                      onChanged:
                          _pilihanBandingkan.containsKey(w.id) ||
                              _pilihanBandingkan.length < 2
                          ? (_) => _ubahPilihanBandingkan(w)
                          : null,
                    ),
                  KartuWisataLebar(
                    wisata: w,
                    namaKategori: namaKategoriWisata(w, _petaKategori),
                    favorit: favorit.apakahFavorit(w.id),
                    onTap: () => widget.onBukaWisata(w),
                    onFavorit: () => widget.onFavorit(w),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ];
  }
}

/// Baris pilihan yang bisa digeser ke samping (dengan jarak tepi halaman).
class _BarisGeser extends StatelessWidget {
  const _BarisGeser({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppUkuran.tepiHalaman),
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Tombol "Urutkan: Paling Populer ▾" yang membuka daftar pilihan urutan.
class _MenuUrutkan extends StatelessWidget {
  const _MenuUrutkan({required this.urutan, required this.onPilih});
  final UrutanWisata urutan;
  final ValueChanged<UrutanWisata> onPilih;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<UrutanWisata>(
      tooltip: tr('Urutkan', 'Sort'),
      initialValue: urutan,
      onSelected: onPilih,
      itemBuilder: (_) => [
        for (final u in UrutanWisata.values)
          PopupMenuItem(
            value: u,
            child: Text(
              u.labelTampil,
              style: AppTeks.jakarta(
                14,
                tebal: u == urutan ? FontWeight.w700 : FontWeight.w400,
                warna: u == urutan ? AppColors.primer : AppColors.navy,
              ),
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primerMuda,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              urutan.labelTampil,
              style: AppTeks.jakarta(
                12.5,
                tebal: FontWeight.w700,
                warna: AppColors.primer,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppColors.primer,
            ),
          ],
        ),
      ),
    );
  }
}
