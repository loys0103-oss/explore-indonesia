import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../data/liburan_bersama_repository.dart';
import '../../models/liburan_bersama.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/pesan_singkat.dart';
import 'widgets/lembar_usulkan_destinasi.dart';

/// Halaman "Usulan Destinasi" sebuah Rencana Liburan Bersama (Langkah 6).
/// arguments: Rencana (dari halaman Detail Rencana).
///
/// - Setiap anggota mengusulkan destinasi (tombol "Usulkan Destinasi").
/// - Setiap anggota memberi suara; boleh memilih lebih dari satu usulan,
///   tetapi hanya satu suara per usulan. Tekan lagi untuk membatalkan.
/// - Urutan dari server: suara terbanyak di atas. Usulan teratas yang
///   punya suara diberi label "Unggul".
/// - Usulan bisa dihapus oleh pengusulnya atau pembuat rencana.
/// - PEMBUAT rencana bisa menekan "Tetapkan" pada satu usulan untuk
///   menjadikannya destinasi final. Voting lalu ditutup (tombol suara,
///   usulkan, dan hapus disembunyikan) sampai pembuat "Buka Voting Lagi".
class UsulanRencanaScreen extends StatefulWidget {
  const UsulanRencanaScreen({super.key});

  @override
  State<UsulanRencanaScreen> createState() => _UsulanRencanaScreenState();
}

class _UsulanRencanaScreenState extends State<UsulanRencanaScreen> {
  final _repo = LiburanBersamaRepository.instance;
  Rencana? _rencana;
  List<UsulanDestinasi> _daftar = [];
  bool _memuat = true;
  String? _galat;

  /// Id usulan yang tombol suaranya sedang diproses (cegah klik ganda).
  final _sedangMemilih = <int>{};

  int? get _idSaya => AuthRepository.instance.penggunaAktif?.id;

  /// Voting ditutup = sudah ada destinasi yang ditetapkan.
  bool get _ditutup => _daftar.any((u) => u.votingDitutup);

  /// Sedang mengirim "Tetapkan"/"Buka Voting Lagi".
  bool _sibuk = false;

  Future<void> _tetapkan(UsulanDestinasi u) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Tetapkan destinasi?', 'Set destination?')),
        content: Text(
          tr(
            '${u.namaDestinasi} akan menjadi destinasi final rencana ini. Voting akan ditutup, dan kamu bisa membukanya lagi nanti.',
            '${u.namaDestinasi} becomes the final destination. Voting will close; you can reopen it later.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Batal', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.sukses),
            child: Text(tr('Ya, Tetapkan', 'Yes, Set')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    await _jalankan(
      () => _repo.tetapkanDestinasi(_rencana!.id, u.id),
      tr(
        '${u.namaDestinasi} ditetapkan sebagai destinasi.',
        '${u.namaDestinasi} set as the destination.',
      ),
    );
  }

  Future<void> _bukaLagi() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Buka voting lagi?', 'Reopen voting?')),
        content: Text(
          tr(
            'Destinasi final dibatalkan. Anggota bisa memberi suara dan mengusulkan destinasi lagi.',
            'The final destination is cleared. Members can vote and propose again.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Batal', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Buka Voting', 'Reopen')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    await _jalankan(
      () => _repo.bukaVotingLagi(_rencana!.id),
      tr('Voting dibuka lagi.', 'Voting reopened.'),
    );
  }

  Future<void> _jalankan(
    Future<List<UsulanDestinasi>> Function() aksi,
    String pesanBerhasil,
  ) async {
    setState(() => _sibuk = true);
    try {
      final hasil = await aksi();
      if (!mounted) return;
      setState(() => _daftar = hasil);
      tampilkanPesan(context, pesanBerhasil);
    } on ApiException catch (e) {
      if (!mounted) return;
      tampilkanPesan(context, e.pesan, gagal: true);
      await _muat();
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rencana != null) return;
    final argumen = ModalRoute.of(context)?.settings.arguments;
    if (argumen is Rencana) {
      _rencana = argumen;
      _muat();
    } else {
      _memuat = false;
      _galat = tr('Rencana tidak ditemukan.', 'Plan not found.');
    }
  }

  Future<void> _muat() async {
    try {
      final hasil = await _repo.ambilUsulan(_rencana!.id);
      if (!mounted) return;
      setState(() {
        _daftar = hasil;
        _galat = null;
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e.pesan;
        _memuat = false;
      });
    }
  }

  Future<void> _ubahSuara(UsulanDestinasi u) async {
    if (_sedangMemilih.contains(u.id)) return;
    setState(() => _sedangMemilih.add(u.id));
    try {
      await _repo.ubahSuara(_rencana!.id, u.id, pilih: !u.sayaMemilih);
      // Muat ulang seluruh daftar supaya urutan (suara terbanyak) ikut benar.
      await _muat();
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    } finally {
      if (mounted) setState(() => _sedangMemilih.remove(u.id));
    }
  }

  Future<void> _usulkan() async {
    final sudah = {for (final u in _daftar) u.destinasiId};
    final baru = await bukaLembarUsulkanDestinasi(
      context,
      rencanaId: _rencana!.id,
      sudahDiusulkan: sudah,
    );
    if (baru == null || !mounted) return;
    tampilkanPesan(
      context,
      tr(
        '${baru.namaDestinasi} diusulkan. Ajak anggota lain memberi suara!',
        '${baru.namaDestinasi} proposed. Ask the others to vote!',
      ),
    );
    await _muat();
  }

  Future<void> _hapus(UsulanDestinasi u) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Hapus usulan?', 'Remove proposal?')),
        content: Text(
          tr(
            '${u.namaDestinasi} dan semua suaranya akan dihapus dari rencana ini.',
            '${u.namaDestinasi} and all its votes will be removed from this plan.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Batal', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.bahaya),
            child: Text(tr('Hapus', 'Remove')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    try {
      await _repo.hapusUsulan(_rencana!.id, u.id);
      if (!mounted) return;
      tampilkanPesan(context, tr('Usulan dihapus.', 'Proposal removed.'));
      await _muat();
    } on ApiException catch (e) {
      if (mounted) tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _rencana;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Usulan Destinasi', 'Destination Votes'))),
      floatingActionButton: r == null || _memuat || _ditutup
          ? null
          : FloatingActionButton.extended(
              onPressed: _usulkan,
              backgroundColor: AppColors.primer,
              foregroundColor: AppColors.putih,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(tr('Usulkan Destinasi', 'Propose a Place')),
            ),
      body: _isi(r),
    );
  }

  Widget _isi(Rencana? r) {
    if (_memuat) return const Center(child: CircularProgressIndicator());
    if (_galat != null || r == null) {
      return KeadaanKosong(
        ikon: Icons.cloud_off_rounded,
        judul: tr('Usulan gagal dimuat', 'Proposals could not be loaded'),
        pesan: _galat ?? '',
        labelTombol: r == null ? null : tr('Coba Lagi', 'Try Again'),
        onTombol: r == null
            ? null
            : () {
                setState(() => _memuat = true);
                _muat();
              },
      );
    }
    if (_daftar.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.how_to_vote_outlined,
        judul: tr('Belum ada usulan', 'No proposals yet'),
        pesan: tr(
          'Jadilah yang pertama mengusulkan destinasi untuk "${r.nama}". Anggota lain lalu memberi suara.',
          'Be the first to propose a destination for "${r.nama}". Other members then vote.',
        ),
        labelTombol: tr('Usulkan Destinasi', 'Propose a Place'),
        onTombol: _usulkan,
      );
    }

    final ditutup = _ditutup;
    final unggul = !ditutup && _daftar.first.jumlahSuara > 0 ? _daftar.first.id : null;
    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          8,
          AppUkuran.tepiHalaman,
          96, // ruang untuk tombol "Usulkan Destinasi"
        ),
        children: [
          if (ditutup)
            _BannerDitutup(
              namaDestinasi: _daftar.first.namaDestinasi,
              sayaPembuat: r.sayaPembuat,
              sibuk: _sibuk,
              onBukaLagi: _bukaLagi,
            )
          else
            Text(
              r.sayaPembuat
                  ? tr(
                      'Tekan "Pilih" pada destinasi yang kamu suka. Setelah semua memilih, tekan "Tetapkan" untuk memutuskan destinasi final.',
                      'Tap "Vote" on places you like. When everyone has voted, tap "Set" to decide the final destination.',
                    )
                  : tr(
                      'Tekan "Pilih" pada destinasi yang kamu suka. Kamu boleh memilih lebih dari satu.',
                      'Tap "Vote" on places you like. You can vote for more than one.',
                    ),
              style: AppTeks.jakarta(13.5, warna: AppColors.teks),
            ),
          const SizedBox(height: 14),
          for (final u in _daftar) ...[
            _KartuUsulan(
              usulan: u,
              jumlahAnggota: r.jumlahAnggota,
              unggul: u.id == unggul,
              ditutup: ditutup,
              sedangMemilih: _sedangMemilih.contains(u.id),
              bisaDihapus: !ditutup && (u.pengusulId == _idSaya || r.sayaPembuat),
              bisaDitetapkan: !ditutup && r.sayaPembuat,
              sibuk: _sibuk,
              onPilih: () => _ubahSuara(u),
              onHapus: () => _hapus(u),
              onTetapkan: () => _tetapkan(u),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

/// Kotak hijau di atas daftar saat destinasi sudah ditetapkan.
class _BannerDitutup extends StatelessWidget {
  const _BannerDitutup({
    required this.namaDestinasi,
    required this.sayaPembuat,
    required this.sibuk,
    required this.onBukaLagi,
  });

  final String namaDestinasi;
  final bool sayaPembuat;
  final bool sibuk;
  final VoidCallback onBukaLagi;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.suksesMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.sukses),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(
                    'Destinasi terpilih: $namaDestinasi',
                    'Chosen destination: $namaDestinasi',
                  ),
                  style: AppTeks.jakarta(
                    14.5,
                    tebal: FontWeight.w700,
                    warna: AppColors.sukses,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            sayaPembuat
                ? tr(
                    'Voting sudah ditutup. Kalau grup berubah pikiran, buka voting lagi.',
                    'Voting is closed. If the group changes its mind, reopen voting.',
                  )
                : tr(
                    'Voting sudah ditutup oleh pembuat rencana.',
                    'Voting was closed by the plan creator.',
                  ),
            style: AppTeks.inter(12.5, warna: AppColors.teks),
          ),
          if (sayaPembuat) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: sibuk ? null : onBukaLagi,
              icon: const Icon(Icons.lock_open_rounded, size: 18),
              label: Text(tr('Buka Voting Lagi', 'Reopen Voting')),
            ),
          ],
        ],
      ),
    );
  }
}

class _KartuUsulan extends StatelessWidget {
  const _KartuUsulan({
    required this.usulan,
    required this.jumlahAnggota,
    required this.unggul,
    required this.ditutup,
    required this.sedangMemilih,
    required this.bisaDihapus,
    required this.bisaDitetapkan,
    required this.sibuk,
    required this.onPilih,
    required this.onHapus,
    required this.onTetapkan,
  });

  final UsulanDestinasi usulan;
  final int jumlahAnggota;
  final bool unggul;

  /// Voting ditutup: tombol suara disembunyikan.
  final bool ditutup;
  final bool sedangMemilih;
  final bool bisaDihapus;

  /// Saya pembuat & voting masih dibuka -> tampilkan tombol "Tetapkan".
  final bool bisaDitetapkan;
  final bool sibuk;
  final VoidCallback onPilih;
  final VoidCallback onHapus;
  final VoidCallback onTetapkan;

  @override
  Widget build(BuildContext context) {
    final u = usulan;
    final bagian = jumlahAnggota == 0
        ? 0.0
        : (u.jumlahSuara / jumlahAnggota).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
        border: Border.all(
          color: u.terpilih
              ? AppColors.sukses
              : unggul
              ? AppColors.primer
              : AppColors.garis,
          width: u.terpilih || unggul ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GambarWisata(url: u.foto, width: 72, height: 72, radius: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (u.terpilih)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.suksesMuda,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 13,
                              color: AppColors.sukses,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tr('Terpilih', 'Chosen'),
                              style: AppTeks.inter(
                                11,
                                tebal: FontWeight.w700,
                                warna: AppColors.sukses,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (unggul)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.aksenMuda,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.emoji_events_outlined,
                              size: 13,
                              color: AppColors.aksenTua,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tr('Unggul', 'Leading'),
                              style: AppTeks.inter(
                                11,
                                tebal: FontWeight.w700,
                                warna: AppColors.aksenTua,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      u.namaDestinasi,
                      style: AppTeks.jakarta(
                        15.5,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (u.provinsi.isNotEmpty) u.provinsi,
                        if (u.harga > 0)
                          tr(
                            'mulai ${Format.rupiah(u.harga)}',
                            'from ${Format.rupiah(u.harga)}',
                          ),
                      ].join(' • '),
                      style: AppTeks.inter(12, warna: AppColors.teks),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr(
                        'Diusulkan oleh ${u.namaPengusul}',
                        'Proposed by ${u.namaPengusul}',
                      ),
                      style: AppTeks.inter(11.5, warna: AppColors.pudar),
                    ),
                  ],
                ),
              ),
              if (bisaDihapus)
                IconButton(
                  tooltip: tr('Hapus usulan', 'Remove proposal'),
                  onPressed: onHapus,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.pudar,
                    size: 20,
                  ),
                ),
            ],
          ),
          if (u.catatan != null && u.catatan!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.latarLembut,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '"${u.catatan}"',
                style: AppTeks.inter(
                  12.5,
                  warna: AppColors.teks,
                ).copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          ],
          const SizedBox(height: 12),
          // ---- Batang suara: berapa anggota yang sudah memilih ----
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: bagian,
              minHeight: 8,
              backgroundColor: AppColors.abuBiru,
              color: u.terpilih
                  ? AppColors.sukses
                  : unggul
                  ? AppColors.primer
                  : AppColors.biruLaut,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        '${u.jumlahSuara} dari $jumlahAnggota anggota memilih',
                        '${u.jumlahSuara} of $jumlahAnggota members voted',
                      ),
                      style: AppTeks.jakarta(
                        13,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    if (u.pemilih.isNotEmpty)
                      Text(
                        u.pemilih.join(', '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTeks.inter(11.5, warna: AppColors.pudar),
                      ),
                  ],
                ),
              ),
              // Voting ditutup: suara tidak bisa diubah lagi.
              if (!ditutup) ...[
                const SizedBox(width: 10),
                _TombolSuara(
                  dipilih: u.sayaMemilih,
                  sedangMemuat: sedangMemilih,
                  onTap: onPilih,
                ),
              ],
            ],
          ),
          // Khusus pembuat rencana: putuskan destinasi final.
          if (bisaDitetapkan) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: sibuk ? null : onTetapkan,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.sukses,
                  backgroundColor: AppColors.suksesMuda,
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.flag_rounded, size: 18),
                label: Text(
                  tr('Tetapkan sebagai Destinasi', 'Set as Destination'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tombol "Pilih" (garis) / "Dipilih" (biru penuh). Tekan lagi = batal.
class _TombolSuara extends StatelessWidget {
  const _TombolSuara({
    required this.dipilih,
    required this.sedangMemuat,
    required this.onTap,
  });

  final bool dipilih;
  final bool sedangMemuat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ikon = sedangMemuat
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            dipilih ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
            size: 18,
          );
    final label = Text(dipilih ? tr('Dipilih', 'Voted') : tr('Pilih', 'Vote'));
    final bentuk = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16),
      ),
    );
    return dipilih
        ? FilledButton.icon(
            onPressed: sedangMemuat ? null : onTap,
            style: bentuk.copyWith(
              backgroundColor: const WidgetStatePropertyAll(AppColors.primer),
            ),
            icon: ikon,
            label: label,
          )
        : OutlinedButton.icon(
            onPressed: sedangMemuat ? null : onTap,
            style: bentuk,
            icon: ikon,
            label: label,
          );
  }
}
