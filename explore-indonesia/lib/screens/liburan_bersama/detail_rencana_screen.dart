import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../data/liburan_bersama_repository.dart';
import '../../models/liburan_bersama.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../utils/salin.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import 'widgets/bantu_rencana.dart';

/// Detail satu Rencana Liburan Bersama.
/// arguments: id rencana (int).
///
/// Isi (Langkah 5): info perjalanan, kotak UNDANGAN (salin tautan / kode),
/// dan daftar anggota. Pembuat bisa menghapus grup; anggota bisa keluar.
/// Usulan destinasi & pengeluaran ditambahkan di langkah berikutnya.
class DetailLiburanBersamaScreen extends StatefulWidget {
  const DetailLiburanBersamaScreen({super.key});

  @override
  State<DetailLiburanBersamaScreen> createState() => _DetailLiburanBersamaScreenState();
}

class _DetailLiburanBersamaScreenState extends State<DetailLiburanBersamaScreen> {
  final _repo = LiburanBersamaRepository.instance;
  int? _id;
  Rencana? _rencana;
  List<UsulanDestinasi> _usulan = [];
  RingkasanBiayaBersama? _biaya;
  String? _galat;
  bool _memproses = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    final argumen = ModalRoute.of(context)?.settings.arguments;
    _id = argumen is int ? argumen : null;
    _muat();
  }

  Future<void> _muat() async {
    final id = _id;
    if (id == null) {
      setState(() => _galat = tr('Rencana tidak ditemukan.', 'Plan not found.'));
      return;
    }
    try {
      // Info grup dulu, lalu usulan destinasi dan biaya
      // (untuk kartu ringkasan voting & biaya).
      final hasil = await _repo.ambil(id);
      final usulan = await _repo.ambilUsulan(id);
      final biaya = await _repo.ambilBiaya(id);
      if (!mounted) return;
      setState(() {
        _rencana = hasil;
        _usulan = usulan;
        _biaya = biaya;
        _galat = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _galat = e.kodeStatus == 404
          ? tr(
              'Rencana tidak ditemukan atau kamu bukan anggotanya lagi.',
              'Plan not found, or you are no longer a member.',
            )
          : e.pesan);
    }
  }

  void _salinUndangan(Rencana r) => salinTeks(
    context,
    teksUndangan(r),
    pesan: tr(
      'Undangan disalin. Tempel di aplikasi chat.',
      'Invite copied. Paste it into a chat app.',
    ),
  );

  /// Lembar pratinjau: pengguna melihat isi undangan sebelum menyalinnya.
  Future<void> _lihatUndangan(Rencana r) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.putih,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (lembar) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Pratinjau Undangan', 'Invitation Preview'),
              style: AppTeks.judulBagian,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.latarLembut,
                borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
              ),
              child: SelectableText(
                teksUndangan(r),
                style: AppTeks.inter(13, warna: AppColors.navy),
              ),
            ),
            const SizedBox(height: 16),
            TombolUtama(
              label: tr('Salin Undangan', 'Copy Invitation'),
              ikon: Icons.copy_rounded,
              onPressed: () {
                Navigator.pop(lembar);
                _salinUndangan(r);
              },
            ),
          ],
        ),
      ),
    ),
  );

  void _salinKode(Rencana r) => salinTeks(
    context,
    r.kodeUndangan,
    pesan: tr('Kode undangan disalin.', 'Invite code copied.'),
  );

  /// Pembuat: hapus grup. Anggota: keluar dari grup.
  Future<void> _hapusAtauKeluar(Rencana r) async {
    final hapus = r.sayaPembuat;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          hapus
              ? tr('Hapus rencana ini?', 'Delete this plan?')
              : tr('Keluar dari rencana ini?', 'Leave this plan?'),
        ),
        content: Text(
          hapus
              ? tr(
                  'Semua anggota, usulan, dan catatan biaya di "${r.nama}" ikut terhapus dan tidak bisa dikembalikan.',
                  'All members, proposals, and expenses in "${r.nama}" will be deleted permanently.',
                )
              : tr(
                  'Kamu bisa bergabung lagi nanti lewat tautan undangan.',
                  'You can join again later with the invite link.',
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
            child: Text(hapus ? tr('Hapus', 'Delete') : tr('Keluar', 'Leave')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    setState(() => _memproses = true);
    try {
      if (hapus) {
        await _repo.hapus(r.id);
      } else {
        await _repo.keluar(r.id);
      }
      if (!mounted) return;
      tampilkanPesan(
        context,
        hapus
            ? tr('Rencana dihapus.', 'Plan deleted.')
            : tr('Kamu sudah keluar dari rencana.', 'You left the plan.'),
      );
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memproses = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _rencana;
    return Scaffold(
      appBar: AppBar(title: Text(r?.nama ?? tr('Rencana', 'Plan'))),
      body: _galat != null
          ? KeadaanKosong(
              ikon: Icons.cloud_off_rounded,
              judul: tr('Rencana gagal dimuat', 'Plan could not be loaded'),
              pesan: _galat!,
              labelTombol: tr('Coba Lagi', 'Try Again'),
              onTombol: () {
                setState(() => _galat = null);
                _muat();
              },
            )
          : r == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppUkuran.tepiHalaman,
                  8,
                  AppUkuran.tepiHalaman,
                  28,
                ),
                children: [
                  _KartuInfo(rencana: r),
                  const SizedBox(height: 14),
                  _KartuVoting(
                    usulan: _usulan,
                    jumlahAnggota: r.jumlahAnggota,
                    onBuka: () async {
                      await Navigator.pushNamed(
                        context,
                        Rute.usulanLiburanBersama,
                        arguments: r,
                      );
                      // Kembali dari halaman voting: perbarui ringkasan.
                      _muat();
                    },
                  ),
                  const SizedBox(height: 14),
                  _KartuBiaya(
                    biaya: _biaya,
                    idSaya: AuthRepository.instance.penggunaAktif?.id ?? 0,
                    onBuka: () async {
                      await Navigator.pushNamed(
                        context,
                        Rute.biayaLiburanBersama,
                        arguments: r,
                      );
                      // Kembali dari halaman biaya: perbarui ringkasan.
                      _muat();
                    },
                  ),
                  const SizedBox(height: 14),
                  _KartuUndangan(
                    rencana: r,
                    onKirimUndangan: () => _lihatUndangan(r),
                    onSalinKode: () => _salinKode(r),
                  ),
                  const SizedBox(height: 14),
                  _KartuAnggota(rencana: r),
                  const SizedBox(height: 24),
                  TombolUtama(
                    label: r.sayaPembuat
                        ? tr('Hapus Rencana', 'Delete Plan')
                        : tr('Keluar dari Rencana', 'Leave Plan'),
                    ikon: r.sayaPembuat
                        ? Icons.delete_outline_rounded
                        : Icons.logout_rounded,
                    gaya: GayaTombol.garis,
                    sedangMemuat: _memproses,
                    onPressed: () => _hapusAtauKeluar(r),
                  ),
                ],
              ),
            ),
    );
  }
}

class _KartuInfo extends StatelessWidget {
  const _KartuInfo({required this.rencana});
  final Rencana rencana;

  @override
  Widget build(BuildContext context) {
    final r = rencana;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primer,
        borderRadius: BorderRadius.circular(AppUkuran.sudutBesar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.nama,
            style: AppTeks.jakarta(
              20,
              tebal: FontWeight.w800,
              warna: AppColors.putih,
            ),
          ),
          const SizedBox(height: 8),
          _BarisPutih(
            Icons.calendar_today_outlined,
            teksTanggalRencana(r.tanggalMulai, r.tanggalSelesai),
          ),
          const SizedBox(height: 4),
          _BarisPutih(
            Icons.people_alt_outlined,
            teksJumlahAnggota(r.jumlahAnggota),
          ),
        ],
      ),
    );
  }
}

class _BarisPutih extends StatelessWidget {
  const _BarisPutih(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    final warna = AppColors.putih.withValues(alpha: 0.9);
    return Row(
      children: [
        Icon(ikon, size: 16, color: warna),
        const SizedBox(width: 8),
        Expanded(child: Text(teks, style: AppTeks.inter(13, warna: warna))),
      ],
    );
  }
}

/// Kotak undangan: kode besar + tombol "Kirim Undangan" & "Salin Kode Saja".
class _KartuUndangan extends StatelessWidget {
  const _KartuUndangan({
    required this.rencana,
    required this.onKirimUndangan,
    required this.onSalinKode,
  });

  final Rencana rencana;
  final VoidCallback onKirimUndangan;
  final VoidCallback onSalinKode;

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
      judul: tr('Ajak Teman', 'Invite Friends'),
      ikonJudul: Icons.person_add_alt_1_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'Kirim undangan ke teman atau keluarga. Mereka cukup memasukkan kode ini di menu Rencana Liburan Bersama > Gabung.',
              'Send an invitation to friends or family. They just enter this code in Group Trip Plans > Join.',
            ),
            style: AppTeks.inter(12.5, warna: AppColors.teks),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primerMuda,
              borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
            ),
            child: Column(
              children: [
                Text(
                  tr('KODE UNDANGAN', 'INVITE CODE'),
                  style: AppTeks.inter(
                    11,
                    tebal: FontWeight.w700,
                    warna: AppColors.pudar,
                  ).copyWith(letterSpacing: 1),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  rencana.kodeUndangan,
                  style: AppTeks.jakarta(
                    24,
                    tebal: FontWeight.w800,
                    warna: AppColors.primer,
                  ).copyWith(letterSpacing: 4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TombolUtama(
            label: tr('Kirim Undangan', 'Send Invitation'),
            ikon: Icons.mail_outline_rounded,
            onPressed: onKirimUndangan,
          ),
          const SizedBox(height: 8),
          TombolUtama(
            label: tr('Salin Kode Saja', 'Copy Code Only'),
            ikon: Icons.copy_rounded,
            gaya: GayaTombol.garis,
            onPressed: onSalinKode,
          ),
        ],
      ),
    );
  }
}

/// Ringkasan voting: destinasi yang sedang unggul + tombol ke halaman voting.
class _KartuVoting extends StatelessWidget {
  const _KartuVoting({
    required this.usulan,
    required this.jumlahAnggota,
    required this.onBuka,
  });

  final List<UsulanDestinasi> usulan;
  final int jumlahAnggota;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    // Kalau sudah ditetapkan, server menaruh usulan terpilih paling atas.
    final terpilih = usulan.isNotEmpty && usulan.first.terpilih ? usulan.first : null;
    final unggul = terpilih ??
        (usulan.isNotEmpty && usulan.first.jumlahSuara > 0 ? usulan.first : null);
    final belumMemilih = terpilih == null &&
        usulan.isNotEmpty &&
        !usulan.any((u) => u.sayaMemilih);

    return KartuPutih(
      judul: tr('Pilih Destinasi', 'Choose a Destination'),
      ikonJudul: Icons.how_to_vote_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (usulan.isEmpty)
            Text(
              tr(
                'Belum ada usulan. Usulkan destinasi, lalu ajak anggota memberi suara.',
                'No proposals yet. Propose a place, then ask members to vote.',
              ),
              style: AppTeks.inter(12.5, warna: AppColors.teks),
            )
          else if (unggul == null)
            Text(
              tr(
                '${usulan.length} usulan, belum ada yang memberi suara.',
                '${usulan.length} proposals, no votes yet.',
              ),
              style: AppTeks.inter(12.5, warna: AppColors.teks),
            )
          else
            Row(
              children: [
                GambarWisata(url: unggul.foto, width: 48, height: 48, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (terpilih != null)
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: AppColors.sukses,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              tr('Destinasi terpilih', 'Chosen destination'),
                              style: AppTeks.inter(
                                11.5,
                                tebal: FontWeight.w700,
                                warna: AppColors.sukses,
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          tr('Sedang unggul', 'Currently leading'),
                          style: AppTeks.inter(11.5, warna: AppColors.pudar),
                        ),
                      Text(
                        unggul.namaDestinasi,
                        style: AppTeks.jakarta(
                          15,
                          tebal: FontWeight.w700,
                          warna: AppColors.navy,
                        ),
                      ),
                      Text(
                        terpilih != null
                            ? tr(
                                'Voting ditutup • ${unggul.jumlahSuara} dari $jumlahAnggota suara',
                                'Voting closed • ${unggul.jumlahSuara} of $jumlahAnggota votes',
                              )
                            : tr(
                                '${unggul.jumlahSuara} dari $jumlahAnggota suara • ${usulan.length} usulan',
                                '${unggul.jumlahSuara} of $jumlahAnggota votes • ${usulan.length} proposals',
                              ),
                        style: AppTeks.inter(12, warna: AppColors.teks),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          if (belumMemilih) ...[
            const SizedBox(height: 8),
            Text(
              tr('Kamu belum memberi suara.', 'You have not voted yet.'),
              style: AppTeks.inter(
                12,
                tebal: FontWeight.w600,
                warna: AppColors.aksenTua,
              ),
            ),
          ],
          const SizedBox(height: 12),
          TombolUtama(
            label: usulan.isEmpty
                ? tr('Usulkan Destinasi', 'Propose a Place')
                : terpilih != null
                ? tr('Lihat Hasil Voting', 'See Voting Results')
                : tr('Lihat Usulan & Pilih', 'See Proposals & Vote'),
            ikon: Icons.arrow_forward,
            ikonDiKanan: true,
            gaya: GayaTombol.sekunder,
            onPressed: onBuka,
          ),
        ],
      ),
    );
  }
}

/// Ringkasan biaya bersama: total + posisi saya (utang / akan menerima).
class _KartuBiaya extends StatelessWidget {
  const _KartuBiaya({
    required this.biaya,
    required this.idSaya,
    required this.onBuka,
  });

  final RingkasanBiayaBersama? biaya;
  final int idSaya;
  final VoidCallback onBuka;

  @override
  Widget build(BuildContext context) {
    final b = biaya;
    final kosong = b == null || b.daftar.isEmpty;

    // Posisi saya: transfer yang harus saya bayar / yang akan saya terima.
    final bayar = [for (final p in b?.penyelesaian ?? const <Penyelesaian>[]) if (p.dariId == idSaya) p];
    final terima = [for (final p in b?.penyelesaian ?? const <Penyelesaian>[]) if (p.keId == idSaya) p];
    final totalBayar = bayar.fold(0, (s, p) => s + p.jumlah);
    final totalTerima = terima.fold(0, (s, p) => s + p.jumlah);

    final (teksSaya, warnaSaya) = totalBayar > 0
        ? (
            bayar.length == 1
                ? tr(
                    'Kamu perlu bayar ${Format.rupiah(totalBayar)} ke ${bayar.first.ke}.',
                    'You owe ${bayar.first.ke} ${Format.rupiah(totalBayar)}.',
                  )
                : tr(
                    'Kamu perlu bayar total ${Format.rupiah(totalBayar)} ke ${bayar.length} orang.',
                    'You owe ${Format.rupiah(totalBayar)} to ${bayar.length} people.',
                  ),
            AppColors.bahaya,
          )
        : totalTerima > 0
        ? (
            tr(
              'Kamu akan menerima ${Format.rupiah(totalTerima)}.',
              'You will receive ${Format.rupiah(totalTerima)}.',
            ),
            AppColors.sukses,
          )
        : (tr('Bagianmu sudah impas.', 'Your share is settled.'), AppColors.sukses);

    return KartuPutih(
      judul: tr('Biaya Bersama', 'Shared Costs'),
      ikonJudul: Icons.account_balance_wallet_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (kosong)
            Text(
              tr(
                'Belum ada pengeluaran. Catat siapa yang membayar transportasi atau penginapan, nanti bagian tiap orang dihitung otomatis.',
                'No expenses yet. Record who paid for transport or lodging and everyone\'s share is worked out automatically.',
              ),
              style: AppTeks.inter(12.5, warna: AppColors.teks),
            )
          else ...[
            Text(
              Format.rupiah(b.total),
              style: AppTeks.jakarta(
                20,
                tebal: FontWeight.w800,
                warna: AppColors.navy,
              ),
            ),
            Text(
              tr(
                '${b.daftar.length} pengeluaran • ± ${Format.rupiah(b.perOrang)} per orang',
                '${b.daftar.length} expenses • ± ${Format.rupiah(b.perOrang)} each',
              ),
              style: AppTeks.inter(12, warna: AppColors.teks),
            ),
            const SizedBox(height: 8),
            Text(
              teksSaya,
              style: AppTeks.inter(12.5, tebal: FontWeight.w600, warna: warnaSaya),
            ),
          ],
          const SizedBox(height: 12),
          TombolUtama(
            label: kosong
                ? tr('Catat Pengeluaran', 'Add Expense')
                : tr('Lihat Pembagian Biaya', 'See Cost Split'),
            ikon: Icons.arrow_forward,
            ikonDiKanan: true,
            gaya: GayaTombol.sekunder,
            onPressed: onBuka,
          ),
        ],
      ),
    );
  }
}

class _KartuAnggota extends StatelessWidget {
  const _KartuAnggota({required this.rencana});
  final Rencana rencana;

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
      judul: tr(
        'Anggota (${rencana.anggota.length})',
        'Members (${rencana.anggota.length})',
      ),
      ikonJudul: Icons.groups_2_outlined,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          for (final a in rencana.anggota)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  AvatarPengguna(nama: a.nama, ukuran: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      a.nama,
                      style: AppTeks.jakarta(
                        14.5,
                        tebal: FontWeight.w600,
                        warna: AppColors.navy,
                      ),
                    ),
                  ),
                  if (a.pembuat)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primerMuda,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        tr('Pembuat', 'Owner'),
                        style: AppTeks.inter(
                          11,
                          tebal: FontWeight.w700,
                          warna: AppColors.primer,
                        ),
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
