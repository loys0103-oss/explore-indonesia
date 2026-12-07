import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../data/favorit_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../data/rencana_repository.dart';
import '../../data/wisata_repository.dart';
import '../../models/aktivitas.dart';
import '../../models/detail_wisata.dart';
import '../../models/fasilitas.dart';
import '../../models/ulasan.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/bilah_bawah.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/judul_bagian.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/lencana.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_favorit.dart';
import '../../widgets/tombol_unduh_offline.dart';
import 'widgets/galeri_foto.dart';
import 'widgets/kartu_kuliner.dart';
import 'widgets/peta_lokasi.dart';
import '../rencana/widgets/lembar_tambah_ke_rencana.dart';
import '../../utils/bahasa.dart';
import '../../widgets/catatan_bahasa_asli.dart';

/// Halaman Detail Wisata (design/DEtail Destinasi Bromo.png dan 3 detail lain).
///
/// SATU halaman untuk SEMUA wisata. Halaman dibuka dengan id wisata:
///   Navigator.pushNamed(context, Rute.detail, arguments: wisata.id);
/// lalu data lengkap diambil dari WisataRepository.ambilDetailLengkap().
///
/// Isi: galeri, nama, lokasi, rating, jam buka, harga, deskripsi, aktivitas,
/// fasilitas, kuliner sekitar, peta, ulasan, favorit, bagikan, dan bilah
/// "Pesan Tiket" yang selalu menempel di bawah.
class DetailWisataScreen extends StatefulWidget {
  const DetailWisataScreen({super.key});

  @override
  State<DetailWisataScreen> createState() => _DetailWisataScreenState();
}

class _DetailWisataScreenState extends State<DetailWisataScreen> {
  Future<DetailWisata?>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Baca id wisata dari argumen halaman (hanya sekali).
    if (_data == null) _muat();
  }

  void _muat() {
    final id = ModalRoute.of(context)?.settings.arguments;
    _data = WisataRepository().ambilDetailLengkap(id is int ? id : -1);
  }

  /// Tombol "Coba Lagi" saat data gagal diambil dari server.
  void _cobaLagi() {
    WisataRepository.muatUlang();
    setState(_muat);
  }

  Future<void> _ubahFavorit(DetailWisata d) async {
    try {
      final jadi = await FavoritRepository.instance.ubah(d.wisata.id);
      if (!mounted) return;
      tampilkanPesan(
        context,
        jadi
            ? tr(
                '${d.wisata.nama} ditambahkan ke favorit',
                '${d.wisata.nama} added to favorites',
              )
            : tr(
                '${d.wisata.nama} dihapus dari favorit',
                '${d.wisata.nama} removed from favorites',
              ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      tampilkanPesan(context, e.pesan, gagal: true);
      // Belum masuk -> buka halaman Login.
      if (e.perluMasuk) Navigator.pushNamed(context, Rute.login);
    }
  }

  /// "Pesan Tiket". Mode server butuh login (pesanan disimpan per akun).
  void _pesan(DetailWisata d) {
    if (PesananServerRepository.pakaiApi && !AuthRepository.instance.sudahMasuk) {
      tampilkanPesan(
        context,
        tr(
          'Masuk ke akunmu dulu untuk memesan tiket.',
          'Please log in first to book tickets.',
        ),
        gagal: true,
      );
      Navigator.pushNamed(context, Rute.login);
      return;
    }
    Navigator.pushNamed(context, Rute.booking, arguments: d);
  }

  /// "Tambah ke Rencana": masukkan destinasi ini ke jadwal perjalanan.
  /// [hargaTiket] = harga per orang yang sama dengan bilah "Pesan Tiket".
  Future<void> _tambahKeRencana(DetailWisata d, int hargaTiket) async {
    final rencana = await LembarTambahKeRencana.buka(
      context,
      wisata: d.wisata,
      hargaTiket: hargaTiket,
    );
    if (rencana == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '${d.wisata.nama} ditambahkan ke "${rencana.judul}"',
              '${d.wisata.nama} added to "${rencana.judul}"',
            ),
          ),
          action: SnackBarAction(
            label: tr('Lihat', 'View'),
            onPressed: () => Navigator.pushNamed(
              context,
              Rute.detailRencana,
              arguments: rencana.id,
            ),
          ),
        ),
      );
  }

  /// "Bagikan": menyalin ringkasan destinasi ke clipboard, supaya bisa
  /// ditempel di aplikasi chat mana pun (tanpa paket tambahan).
  void _bagikan(DetailWisata d) {
    final w = d.wisata;
    salinTeks(
      context,
      tr(
        '${w.nama} - ${w.lokasi}\n★ ${w.rating.toStringAsFixed(1)} • Tiket dewasa ${Format.rupiah(d.hargaDewasa)}\n${teksData(w.deskripsi, w.deskripsiEn)}\nTemukan di aplikasi Explore Indonesia.',
        '${w.nama} - ${w.lokasi}\n★ ${w.rating.toStringAsFixed(1)} • Adult ticket ${Format.rupiah(d.hargaDewasa)}\n${teksData(w.deskripsi, w.deskripsiEn)}\nFind it on the Explore Indonesia app.',
      ),
      pesan: tr(
        'Info destinasi disalin. Tempel di aplikasi chat untuk berbagi.',
        'Destination info copied. Paste it into a chat app to share.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DetailWisata?>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          // Server mati / tidak bisa dihubungi -> beda dengan "tidak ditemukan".
          final e = snapshot.error;
          return Scaffold(
            appBar: AppBar(),
            body: KeadaanKosong(
              ikon: Icons.wifi_off_rounded,
              judul: tr('Gagal memuat data', 'Failed to load data'),
              pesan: e is ApiException
                  ? e.pesan
                  : tr('Terjadi kesalahan.', 'Something went wrong.'),
              labelTombol: tr('Coba Lagi', 'Try Again'),
              onTombol: _cobaLagi,
            ),
          );
        }
        final d = snapshot.data;
        if (d == null) {
          return Scaffold(
            appBar: AppBar(),
            body: KeadaanKosong(
              ikon: Icons.travel_explore_rounded,
              judul: tr('Destinasi tidak ditemukan', 'Destination not found'),
              pesan: tr(
                'Destinasi ini mungkin sudah tidak tersedia.',
                'This destination may no longer be available.',
              ),
              labelTombol: tr('Kembali', 'Back'),
              onTombol: () => Navigator.pop(context),
            ),
          );
        }
        return _tampilan(d);
      },
    );
  }

  Widget _tampilan(DetailWisata d) {
    final w = d.wisata;
    final favorit = FavoritRepository.instance;
    const tepi = AppUkuran.tepiHalaman;
    // Mode server (Langkah 7): harga = harga destinasi di Supabase, dan
    // semua destinasi Aktif bisa dipesan (tidak butuh data tiket contoh).
    final modeServer = PesananServerRepository.pakaiApi;
    final hargaTiket = modeServer ? w.hargaMulai : d.hargaDewasa;
    final bisaDipesan = modeServer ? w.hargaMulai > 0 : d.tiket.isNotEmpty;

    Widget tombolBulat(IconData ikon, String tip, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.all(6),
          child: IconButton.filled(
            tooltip: tip,
            style: IconButton.styleFrom(backgroundColor: AppColors.putih),
            onPressed: onTap,
            icon: Icon(ikon, color: AppColors.navy, size: 20),
          ),
        );

    return Scaffold(
      // ---- Bilah "Pesan Tiket" yang selalu terlihat ----
      bottomNavigationBar: BilahBawah(
        label: modeServer
            ? tr('Harga tiket', 'Ticket price')
            : tr('Tiket dewasa', 'Adult ticket'),
        nilai: Format.harga(hargaTiket),
        keterangan: tr('/orang', '/person'),
        labelTombol: tr('Pesan Tiket', 'Book Ticket'),
        ikonTombol: Icons.confirmation_number_outlined,
        onTombol: !bisaDipesan ? null : () => _pesan(d),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AppColors.latar,
            leading: tombolBulat(
              Icons.arrow_back,
              tr('Kembali', 'Back'),
              () => Navigator.pop(context),
            ),
            actions: [
              tombolBulat(
                Icons.share_outlined,
                tr('Bagikan', 'Share'),
                () => _bagikan(d),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: ListenableBuilder(
                  listenable: favorit,
                  builder: (context, _) => TombolFavorit(
                    aktif: favorit.apakahFavorit(w.id),
                    ukuran: 40,
                    onTap: () => _ubahFavorit(d),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: GaleriFoto(foto: d.semuaFoto),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(tepi, 18, tepi, 28),
            sliver: SliverList.list(
              children: [
                // ---- Judul ----
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Lencana(teks: trNama(d.namaKategori)),
                    for (final l in w.label.where((l) => l != d.namaKategori))
                      Lencana(
                        teks: trNama(l),
                        warnaLatar: AppColors.aksenMuda,
                        warnaTeks: AppColors.aksenTua,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(w.nama, style: AppTeks.judulHalaman),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 17,
                      color: AppColors.primer,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        w.alamat,
                        style: AppTeks.jakarta(13.5, warna: AppColors.teks),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ---- Ringkasan: rating, jam buka, harga ----
                Row(
                  children: [
                    Expanded(
                      child: _KotakInfo(
                        ikon: Icons.star_rounded,
                        warnaIkon: AppColors.aksen,
                        judul: w.rating.toStringAsFixed(1),
                        keterangan: tr(
                          '${Format.angka(w.jumlahUlasan)} ulasan',
                          '${Format.angka(w.jumlahUlasan)} reviews',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _KotakInfo(
                        ikon: Icons.schedule_rounded,
                        judul: tr('Jam Buka', 'Opening Hours'),
                        keterangan: w.jamOperasional,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _KotakInfo(
                        ikon: Icons.confirmation_number_outlined,
                        judul: tr('Tiket', 'Ticket'),
                        keterangan: modeServer
                            ? tr(
                                '${Format.harga(hargaTiket)} / orang',
                                '${Format.harga(hargaTiket)} / person',
                              )
                            : tr(
                                'Dewasa ${Format.harga(d.hargaDewasa)}',
                                'Adult ${Format.harga(d.hargaDewasa)}',
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ---- Tambah ke Rencana Perjalanan ----
                ListenableBuilder(
                  listenable: RencanaRepository.instance,
                  builder: (context, _) {
                    final sudahAda = RencanaRepository.instance.semua.any(
                      (r) => r.berisiWisata(w.id),
                    );
                    return OutlinedButton.icon(
                      key: const ValueKey('tambah-ke-rencana'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () => _tambahKeRencana(d, hargaTiket),
                      icon: Icon(
                        sudahAda
                            ? Icons.event_available
                            : Icons.edit_calendar_outlined,
                      ),
                      label: Text(
                        sudahAda
                            ? tr(
                                'Sudah di Rencana • Tambah Lagi',
                                'In a Plan • Add Again',
                              )
                            : tr('Tambah ke Rencana', 'Add to Plan'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),

                // ---- Mode Perjalanan Offline ----
                TombolUnduhOffline(destinasiId: w.id),
                const SizedBox(height: 24),

                // ---- Tentang ----
                Text(
                  tr('Tentang Destinasi', 'About the Destination'),
                  style: AppTeks.judulBagian,
                ),
                const SizedBox(height: 6),
                // Data server tanpa terjemahan English -> catatan fallback.
                CatatanBahasaAsli(
                  tampil: tanpaTerjemahan([
                    w.deskripsiEn,
                    for (final a in d.aktivitas) a.deskripsiEn,
                    for (final f in d.fasilitas) f.namaEn,
                    for (final k in d.kuliner) k.deskripsiEn,
                    for (final t in d.tiket) t.keteranganEn,
                  ]),
                ),
                Text(teksData(w.deskripsi, w.deskripsiEn), style: AppTeks.isi),
                const SizedBox(height: 14),

                // ---- Harga per jenis tiket ----
                if (d.tiket.isNotEmpty) ...[
                  _DaftarHargaTiket(detail: d),
                  const SizedBox(height: 24),
                ],

                // ---- Aktivitas ----
                if (d.aktivitas.isNotEmpty) ...[
                  JudulBagian(
                    judul: tr('Aktivitas Wisata', 'Activities'),
                    subjudul: tr(
                      'Hanya yang tersedia di lokasi ini',
                      'Only those available at this location',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 236,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: d.aktivitas.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) =>
                          _KartuAktivitas(aktivitas: d.aktivitas[i]),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // ---- Fasilitas ----
                if (d.fasilitas.isNotEmpty) ...[
                  Text(
                    tr('Fasilitas Kawasan Wisata', 'Facilities'),
                    style: AppTeks.judulBagian,
                  ),
                  const SizedBox(height: 10),
                  _KisiFasilitas(daftar: d.fasilitas),
                  const SizedBox(height: 24),
                ],

                // ---- Kuliner sekitar ----
                Text(
                  tr('Kuliner Sekitar', 'Nearby Food'),
                  style: AppTeks.judulBagian,
                ),
                Text(
                  tr(
                    'Santapan khas di dekat destinasi (informasi saja)',
                    'Local food near the destination (information only)',
                  ),
                  style: AppTeks.kecil,
                ),
                const SizedBox(height: 10),
                if (d.kuliner.isEmpty)
                  Text(
                    tr(
                      'Belum ada data kuliner di sekitar destinasi ini.',
                      'No food data around this destination yet.',
                    ),
                    style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
                  )
                else
                  for (final k in d.kuliner) ...[
                    KartuKuliner(kuliner: k),
                    const SizedBox(height: 12),
                  ],
                const SizedBox(height: 16),

                // ---- Lokasi ----
                Text(
                  tr('Lokasi & Akses', 'Location & Access'),
                  style: AppTeks.judulBagian,
                ),
                const SizedBox(height: 10),
                PetaLokasi(wisata: w),
                const SizedBox(height: 24),

                // ---- Ulasan ----
                _BagianUlasan(detail: d),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KotakInfo extends StatelessWidget {
  const _KotakInfo({
    required this.ikon,
    required this.judul,
    required this.keterangan,
    this.warnaIkon = AppColors.primer,
  });

  final IconData ikon;
  final String judul;
  final String keterangan;
  final Color warnaIkon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 20, color: warnaIkon),
          const SizedBox(height: 4),
          Text(
            judul,
            style: AppTeks.jakarta(
              13.5,
              tebal: FontWeight.w800,
              warna: AppColors.navy,
            ),
          ),
          Text(
            keterangan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTeks.inter(11, warna: AppColors.teks),
          ),
        ],
      ),
    );
  }
}

class _DaftarHargaTiket extends StatelessWidget {
  const _DaftarHargaTiket({required this.detail});
  final DetailWisata detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Harga Tiket Masuk', 'Entry Ticket Prices'),
            style: AppTeks.subjudul,
          ),
          const SizedBox(height: 6),
          for (final t in detail.tiket)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${trNama(t.jenis)} (${teksData(t.keterangan, t.keteranganEn)})',
                      style: AppTeks.jakarta(13, warna: AppColors.teks),
                    ),
                  ),
                  Text(
                    Format.harga(t.harga),
                    style: AppTeks.jakarta(
                      13.5,
                      tebal: FontWeight.w700,
                      warna: AppColors.primer,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _KartuAktivitas extends StatelessWidget {
  const _KartuAktivitas({required this.aktivitas});
  final Aktivitas aktivitas;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        boxShadow: AppUkuran.bayanganKartu,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              GambarWisata(url: aktivitas.foto, width: 220, height: 120),
              if (aktivitas.durasi.isNotEmpty)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Lencana(
                    teks: teksData(aktivitas.durasi, aktivitas.durasiEn),
                    ikon: Icons.timer_outlined,
                    warnaLatar: AppColors.navy.withValues(alpha: 0.7),
                    warnaTeks: AppColors.putih,
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teksData(aktivitas.nama, aktivitas.namaEn),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(
                    14,
                    tebal: FontWeight.w800,
                    warna: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  teksData(aktivitas.deskripsi, aktivitas.deskripsiEn),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTeks.jakarta(12, tinggiBaris: 1.4),
                ),
                // Harga & kuota dari tabel aktivitas di admin (kalau ada).
                if (aktivitas.harga != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    [
                      aktivitas.harga == 0
                          ? tr('Gratis', 'Free')
                          : tr(
                              '${Format.harga(aktivitas.harga!)} / orang',
                              '${Format.harga(aktivitas.harga!)} / person',
                            ),
                      if ((aktivitas.kuota ?? 0) > 0)
                        tr(
                          'kuota ${aktivitas.kuota}',
                          'quota ${aktivitas.kuota}',
                        ),
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTeks.jakarta(
                      12,
                      tebal: FontWeight.w700,
                      warna: AppColors.primer,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KisiFasilitas extends StatelessWidget {
  const _KisiFasilitas({required this.daftar});
  final List<Fasilitas> daftar;

  static IconData _ikon(String kunci) => switch (kunci) {
    'parkir' => Icons.local_parking_rounded,
    'toilet' => Icons.wc_rounded,
    'musala' => Icons.mosque_outlined,
    'makan' => Icons.restaurant_outlined,
    'pemandu' => Icons.support_agent_rounded,
    'p3k' => Icons.medical_services_outlined,
    'dermaga' => Icons.directions_boat_outlined,
    _ => Icons.check_circle_outline,
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, ukuran) {
        final lebar = (ukuran.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final f in daftar)
              SizedBox(
                width: lebar,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primerLembut,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _ikon(f.ikon),
                        size: 19,
                        color: AppColors.primer,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            teksData(f.nama, f.namaEn),
                            style: AppTeks.jakarta(
                              12.5,
                              tebal: FontWeight.w700,
                              warna: AppColors.navy,
                            ),
                          ),
                          Text(
                            teksData(f.keterangan, f.keteranganEn),
                            style: AppTeks.inter(11, warna: AppColors.teks),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BagianUlasan extends StatelessWidget {
  const _BagianUlasan({required this.detail});
  final DetailWisata detail;

  @override
  Widget build(BuildContext context) {
    final w = detail.wisata;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Rating & Ulasan', 'Ratings & Reviews'),
          style: AppTeks.judulBagian,
        ),
        const SizedBox(height: 10),
        // Ulasan = tulisan asli pengguna, tidak diterjemahkan.
        CatatanBahasaAsli(
          tampil: bahasaInggris,
          teks: 'Reviews are shown exactly as written by users.',
        ),
        Row(
          children: [
            Text(
              w.rating.toStringAsFixed(1),
              style: AppTeks.jakarta(
                36,
                tebal: FontWeight.w800,
                warna: AppColors.navy,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Bintang(nilai: w.rating.round()),
                Text(
                  tr(
                    'dari ${Format.angka(w.jumlahUlasan)} ulasan',
                    'from ${Format.angka(w.jumlahUlasan)} reviews',
                  ),
                  style: AppTeks.kecil,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (detail.ulasan.isEmpty)
          Text(
            tr(
              'Belum ada ulasan tertulis untuk destinasi ini.',
              'No written reviews for this destination yet.',
            ),
            style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
          )
        else
          for (final u in detail.ulasan) _KartuUlasan(ulasan: u),
      ],
    );
  }
}

class _KartuUlasan extends StatelessWidget {
  const _KartuUlasan({required this.ulasan});
  final Ulasan ulasan;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarPengguna(nama: ulasan.namaPengguna, ukuran: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ulasan.namaPengguna,
                      style: AppTeks.jakarta(
                        13.5,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    Text(
                      Format.tanggalPendek(ulasan.tanggal),
                      style: AppTeks.kecil,
                    ),
                  ],
                ),
              ),
              _Bintang(nilai: ulasan.rating, ukuran: 14),
            ],
          ),
          const SizedBox(height: 8),
          Text(ulasan.komentar, style: AppTeks.jakarta(13, tinggiBaris: 1.45)),
        ],
      ),
    );
  }
}

class _Bintang extends StatelessWidget {
  const _Bintang({required this.nilai, this.ukuran = 18});
  final int nilai;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= nilai ? Icons.star_rounded : Icons.star_outline_rounded,
            size: ukuran,
            color: AppColors.aksen,
          ),
      ],
    );
  }
}
