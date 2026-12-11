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
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/pesan_singkat.dart';
import 'widgets/bantu_rencana.dart';
import 'widgets/lembar_catat_pengeluaran.dart';

/// Halaman "Biaya Bersama" sebuah Rencana Liburan Bersama (Langkah 7).
/// arguments: Rencana (dari halaman Detail Rencana, beserta anggotanya).
///
/// Isi halaman, dari atas:
/// 1. Ringkasan: total pengeluaran & bagian per orang.
/// 2. "Siapa bayar ke siapa": transfer yang perlu dilakukan supaya lunas.
///    Pengirim/penerima bisa menekan "Tandai Lunas"; transfer yang sudah
///    lunas pindah ke bagian "Sudah Lunas" (bisa dibatalkan).
/// 3. Saldo tiap anggota: sudah bayar berapa, bagiannya berapa.
/// 4. Riwayat pengeluaran. Ketuk untuk mengubah/menghapus (kalau boleh).
///
/// Semua hitungan dilakukan SERVER (App\Support\PembagianBiaya), jadi
/// semua anggota melihat angka yang sama.
class BiayaRencanaScreen extends StatefulWidget {
  const BiayaRencanaScreen({super.key});

  @override
  State<BiayaRencanaScreen> createState() => _BiayaRencanaScreenState();
}

class _BiayaRencanaScreenState extends State<BiayaRencanaScreen> {
  final _repo = LiburanBersamaRepository.instance;
  Rencana? _rencana;
  RingkasanBiayaBersama? _biaya;
  bool _memuat = true;
  String? _galat;

  int get _idSaya => AuthRepository.instance.penggunaAktif?.id ?? 0;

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
      final hasil = await _repo.ambilBiaya(_rencana!.id);
      if (!mounted) return;
      setState(() {
        _biaya = hasil;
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

  /// Catat baru ([lama] kosong) atau ubah pengeluaran [lama].
  Future<void> _bukaLembar([PengeluaranRencana? lama]) async {
    final hasil = await bukaLembarCatatPengeluaran(
      context,
      rencana: _rencana!,
      idSaya: _idSaya,
      lama: lama,
    );
    if (hasil == null || !mounted) return;
    setState(() => _biaya = hasil);
    tampilkanPesan(
      context,
      tr('Pembagian biaya diperbarui.', 'Cost split updated.'),
    );
  }

  /// Sedang mengirim "Tandai Lunas"/"Batalkan" (tombol dimatikan sementara).
  bool _sibuk = false;

  /// Tandai transfer [p] sudah lunas, setelah pengguna yakin.
  Future<void> _tandaiLunas(Penyelesaian p) async {
    final dari = p.dariId == _idSaya ? tr('kamu', 'you') : p.dari;
    final ke = p.keId == _idSaya ? tr('kamu', 'you') : p.ke;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Tandai sudah lunas?', 'Mark as paid?')),
        content: Text(
          tr(
            'Pastikan uang ${Format.rupiah(p.jumlah)} dari $dari ke $ke sudah benar-benar ditransfer. Semua anggota akan melihat tanda lunas ini.',
            'Make sure ${Format.rupiah(p.jumlah)} from $dari to $ke has really been transferred. All members will see it as paid.',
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
            child: Text(tr('Ya, Sudah Lunas', 'Yes, Paid')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    await _jalankan(
      () => _repo.tandaiLunas(_rencana!.id, p),
      tr('Ditandai lunas.', 'Marked as paid.'),
    );
  }

  /// Batalkan tanda lunas [l] (mis. salah tekan).
  Future<void> _batalkanLunas(PelunasanRencana l) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Batalkan tanda lunas?', 'Undo paid mark?')),
        content: Text(
          tr(
            'Transfer ${Format.rupiah(l.jumlah)} dari ${l.dari} ke ${l.ke} akan kembali muncul sebagai belum dibayar.',
            'The ${Format.rupiah(l.jumlah)} transfer from ${l.dari} to ${l.ke} will show as unpaid again.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Tidak', 'No')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.bahaya),
            child: Text(tr('Batalkan', 'Undo')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    await _jalankan(
      () => _repo.batalkanLunas(_rencana!.id, l.id),
      tr('Tanda lunas dibatalkan.', 'Paid mark removed.'),
    );
  }

  Future<void> _jalankan(
    Future<RingkasanBiayaBersama> Function() aksi,
    String pesanBerhasil,
  ) async {
    setState(() => _sibuk = true);
    try {
      final hasil = await aksi();
      if (!mounted) return;
      setState(() => _biaya = hasil);
      tampilkanPesan(context, pesanBerhasil);
    } on ApiException catch (e) {
      if (!mounted) return;
      tampilkanPesan(context, e.pesan, gagal: true);
      await _muat(); // angka mungkin sudah berubah oleh anggota lain
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Biaya Bersama', 'Shared Costs'))),
      floatingActionButton: _rencana == null || _memuat || _galat != null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _bukaLembar(),
              backgroundColor: AppColors.primer,
              foregroundColor: AppColors.putih,
              icon: const Icon(Icons.add_card_rounded),
              label: Text(tr('Catat Pengeluaran', 'Add Expense')),
            ),
      body: _isi(),
    );
  }

  Widget _isi() {
    final r = _rencana;
    final b = _biaya;
    if (_memuat) return const Center(child: CircularProgressIndicator());
    if (_galat != null || r == null || b == null) {
      return KeadaanKosong(
        ikon: Icons.cloud_off_rounded,
        judul: tr('Biaya gagal dimuat', 'Costs could not be loaded'),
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
    if (b.daftar.isEmpty) {
      return KeadaanKosong(
        ikon: Icons.receipt_long_outlined,
        judul: tr('Belum ada pengeluaran', 'No expenses yet'),
        pesan: tr(
          'Catat siapa yang sudah membayar transportasi, penginapan, atau makan. Aplikasi akan menghitung bagian tiap anggota.',
          'Record who paid for transport, lodging or food. The app works out everyone\'s share.',
        ),
        labelTombol: tr('Catat Pengeluaran', 'Add Expense'),
        onTombol: () => _bukaLembar(),
      );
    }

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          8,
          AppUkuran.tepiHalaman,
          96, // ruang untuk tombol "Catat Pengeluaran"
        ),
        children: [
          _KartuTotal(biaya: b),
          const SizedBox(height: 14),
          _KartuPenyelesaian(
            biaya: b,
            idSaya: _idSaya,
            sibuk: _sibuk,
            onTandaiLunas: _tandaiLunas,
            onBatalkan: _batalkanLunas,
          ),
          const SizedBox(height: 14),
          _KartuSaldo(biaya: b, idSaya: _idSaya),
          const SizedBox(height: 14),
          _KartuRiwayat(biaya: b, onKetuk: _bukaLembar),
        ],
      ),
    );
  }
}

// ======================================================== kartu-kartu

/// Kotak biru di atas: total & bagian per orang.
class _KartuTotal extends StatelessWidget {
  const _KartuTotal({required this.biaya});
  final RingkasanBiayaBersama biaya;

  @override
  Widget build(BuildContext context) {
    final putihPudar = AppColors.putih.withValues(alpha: 0.8);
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
            tr('Total pengeluaran', 'Total spent'),
            style: AppTeks.inter(12.5, warna: putihPudar),
          ),
          const SizedBox(height: 2),
          Text(
            Format.rupiah(biaya.total),
            style: AppTeks.jakarta(
              26,
              tebal: FontWeight.w800,
              warna: AppColors.putih,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            tr(
              'Dibagi rata ${biaya.jumlahAnggota} anggota: ± ${Format.rupiah(biaya.perOrang)} per orang',
              'Split equally among ${biaya.jumlahAnggota}: ± ${Format.rupiah(biaya.perOrang)} each',
            ),
            style: AppTeks.inter(13, warna: AppColors.putih),
          ),
          Text(
            tr(
              '${biaya.daftar.length} catatan pengeluaran',
              '${biaya.daftar.length} expenses recorded',
            ),
            style: AppTeks.inter(12, warna: putihPudar),
          ),
        ],
      ),
    );
  }
}

/// "Siapa bayar ke siapa" supaya semua lunas, plus riwayat "Sudah Lunas".
class _KartuPenyelesaian extends StatelessWidget {
  const _KartuPenyelesaian({
    required this.biaya,
    required this.idSaya,
    required this.sibuk,
    required this.onTandaiLunas,
    required this.onBatalkan,
  });

  final RingkasanBiayaBersama biaya;
  final int idSaya;
  final bool sibuk;
  final ValueChanged<Penyelesaian> onTandaiLunas;
  final ValueChanged<PelunasanRencana> onBatalkan;

  @override
  Widget build(BuildContext context) {
    final daftar = biaya.penyelesaian;
    return KartuPutih(
      judul: tr('Siapa Bayar ke Siapa', 'Who Pays Whom'),
      ikonJudul: Icons.swap_horiz_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (daftar.isEmpty)
            _KotakBeres(semuaLunas: biaya.semuaLunas)
          else
            for (final p in daftar)
              _BarisTransfer(
                penyelesaian: p,
                idSaya: idSaya,
                sibuk: sibuk,
                onTandaiLunas: () => onTandaiLunas(p),
              ),
          if (biaya.pelunasan.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              tr('Sudah Lunas', 'Already Paid'),
              style: AppTeks.jakarta(13, tebal: FontWeight.w700, warna: AppColors.navy),
            ),
            const SizedBox(height: 8),
            for (final l in biaya.pelunasan)
              _BarisLunas(
                pelunasan: l,
                idSaya: idSaya,
                sibuk: sibuk,
                onBatalkan: () => onBatalkan(l),
              ),
          ],
        ],
      ),
    );
  }
}

/// Pesan saat tidak ada lagi yang perlu transfer.
class _KotakBeres extends StatelessWidget {
  const _KotakBeres({required this.semuaLunas});
  final bool semuaLunas;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.suksesMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.sukses),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              semuaLunas
                  ? tr(
                      'Semua biaya sudah beres 🎉 Tidak ada lagi yang perlu transfer.',
                      'All costs settled 🎉 No more transfers needed.',
                    )
                  : tr(
                      'Semua sudah impas. Tidak ada yang perlu transfer.',
                      'All settled. No transfers needed.',
                    ),
              style: AppTeks.inter(13, warna: AppColors.sukses),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisTransfer extends StatelessWidget {
  const _BarisTransfer({
    required this.penyelesaian,
    required this.idSaya,
    required this.sibuk,
    required this.onTandaiLunas,
  });

  final Penyelesaian penyelesaian;
  final int idSaya;
  final bool sibuk;
  final VoidCallback onTandaiLunas;

  @override
  Widget build(BuildContext context) {
    final p = penyelesaian;
    final libatkanSaya = p.dariId == idSaya || p.keId == idSaya;
    final dari = p.dariId == idSaya ? tr('Kamu', 'You') : p.dari;
    final ke = p.keId == idSaya ? tr('kamu', 'you') : p.ke;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: libatkanSaya ? AppColors.aksenMuda : AppColors.latarLembut,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AvatarPengguna(nama: p.dari, ukuran: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: dari,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: tr(' bayar ke ', ' pays ')),
                      TextSpan(
                        text: ke,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  style: AppTeks.inter(13, warna: AppColors.navy),
                ),
              ),
              Text(
                Format.rupiah(p.jumlah),
                style: AppTeks.jakarta(
                  14,
                  tebal: FontWeight.w700,
                  warna: libatkanSaya ? AppColors.aksenTua : AppColors.navy,
                ),
              ),
            ],
          ),
          // Hanya pengirim atau penerima yang bisa menandai lunas.
          if (libatkanSaya) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: sibuk ? null : onTandaiLunas,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.sukses,
                  foregroundColor: AppColors.putih,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(tr('Tandai Lunas', 'Mark as Paid')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu transfer yang sudah lunas: ✅ nama, jumlah, tanggal, [Batalkan].
class _BarisLunas extends StatelessWidget {
  const _BarisLunas({
    required this.pelunasan,
    required this.idSaya,
    required this.sibuk,
    required this.onBatalkan,
  });

  final PelunasanRencana pelunasan;
  final int idSaya;
  final bool sibuk;
  final VoidCallback onBatalkan;

  @override
  Widget build(BuildContext context) {
    final l = pelunasan;
    final dari = l.dariId == idSaya ? tr('Kamu', 'You') : l.dari;
    final ke = l.keId == idSaya ? tr('kamu', 'you') : l.ke;
    final tanggal = l.dibuat;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: AppColors.suksesMuda,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.sukses, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: dari,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: tr(' → ', ' → ')),
                      TextSpan(
                        text: ke,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: '  ${Format.rupiah(l.jumlah)}'),
                    ],
                  ),
                  style: AppTeks.inter(13, warna: AppColors.navy),
                ),
                const SizedBox(height: 2),
                Text(
                  tanggal == null
                      ? tr('Lunas', 'Paid')
                      : tr(
                          'Lunas · ${Format.tanggalJam(tanggal)}',
                          'Paid · ${Format.tanggalJam(tanggal)}',
                        ),
                  style: AppTeks.inter(12, warna: AppColors.sukses),
                ),
              ],
            ),
          ),
          if (l.bisaDibatalkan)
            TextButton(
              onPressed: sibuk ? null : onBatalkan,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.bahaya,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(tr('Batalkan', 'Undo')),
            ),
        ],
      ),
    );
  }
}

/// Posisi tiap anggota: sudah bayar, bagian, dan selisihnya.
class _KartuSaldo extends StatelessWidget {
  const _KartuSaldo({required this.biaya, required this.idSaya});
  final RingkasanBiayaBersama biaya;
  final int idSaya;

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
      judul: tr('Saldo Anggota', 'Member Balances'),
      ikonJudul: Icons.account_balance_wallet_outlined,
      child: Column(
        children: [
          for (final o in biaya.orang) ...[
            Row(
              children: [
                AvatarPengguna(nama: o.nama, ukuran: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.penggunaId == idSaya
                            ? tr('${o.nama} (kamu)', '${o.nama} (you)')
                            : o.masihAnggota
                            ? o.nama
                            : tr('${o.nama} (sudah keluar)', '${o.nama} (left)'),
                        style: AppTeks.jakarta(
                          14,
                          tebal: FontWeight.w600,
                          warna: AppColors.navy,
                        ),
                      ),
                      Text(
                        tr(
                              'Bayar ${Format.rupiah(o.sudahBayar)} • Bagian ${Format.rupiah(o.bagian)}',
                              'Paid ${Format.rupiah(o.sudahBayar)} • Share ${Format.rupiah(o.bagian)}',
                            ) +
                            // Transfer yang sudah ditandai lunas.
                            (o.sudahTransfer > 0
                                ? tr(
                                    ' • Sudah transfer ${Format.rupiah(o.sudahTransfer)}',
                                    ' • Sent ${Format.rupiah(o.sudahTransfer)}',
                                  )
                                : o.sudahTransfer < 0
                                ? tr(
                                    ' • Sudah terima ${Format.rupiah(-o.sudahTransfer)}',
                                    ' • Received ${Format.rupiah(-o.sudahTransfer)}',
                                  )
                                : ''),
                        style: AppTeks.inter(11.5, warna: AppColors.pudar),
                      ),
                    ],
                  ),
                ),
                _LabelSaldo(saldo: o.saldo),
              ],
            ),
            if (o != biaya.orang.last) const Divider(height: 20),
          ],
        ],
      ),
    );
  }
}

/// Plus (hijau) = akan menerima, minus (merah) = masih kurang bayar.
class _LabelSaldo extends StatelessWidget {
  const _LabelSaldo({required this.saldo});
  final int saldo;

  @override
  Widget build(BuildContext context) {
    final (teks, warna, latar) = saldo > 0
        ? (
            '+${Format.rupiah(saldo)}',
            AppColors.sukses,
            AppColors.suksesMuda,
          )
        : saldo < 0
        ? (
            '-${Format.rupiah(-saldo)}',
            AppColors.bahaya,
            AppColors.bahayaMuda,
          )
        : (tr('Impas', 'Even'), AppColors.teks, AppColors.abuBiru);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        teks,
        style: AppTeks.inter(12, tebal: FontWeight.w700, warna: warna),
      ),
    );
  }
}

/// Riwayat pengeluaran, yang terakhir dicatat di atas.
class _KartuRiwayat extends StatelessWidget {
  const _KartuRiwayat({required this.biaya, required this.onKetuk});
  final RingkasanBiayaBersama biaya;
  final void Function(PengeluaranRencana) onKetuk;

  @override
  Widget build(BuildContext context) {
    return KartuPutih(
      judul: tr('Riwayat Pengeluaran', 'Expense History'),
      ikonJudul: Icons.receipt_long_outlined,
      child: Column(
        children: [
          for (final p in biaya.daftar)
            InkWell(
              borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
              onTap: p.bisaDiubah ? () => onKetuk(p) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primerMuda,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        ikonKategori(p.kategori),
                        color: AppColors.primer,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.judul,
                            style: AppTeks.jakarta(
                              14,
                              tebal: FontWeight.w600,
                              warna: AppColors.navy,
                            ),
                          ),
                          Text(
                            [
                              tr('Dibayar ${p.namaPembayar}', 'Paid by ${p.namaPembayar}'),
                              labelKategori(p.kategori),
                              if (p.tanggal != null) Format.tanggalPendek(p.tanggal!),
                            ].join(' • '),
                            style: AppTeks.inter(11.5, warna: AppColors.pudar),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Format.rupiah(p.jumlah),
                      style: AppTeks.jakarta(
                        13.5,
                        tebal: FontWeight.w700,
                        warna: AppColors.navy,
                      ),
                    ),
                    if (p.bisaDiubah)
                      const Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: AppColors.pudar,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            tr(
              'Ketuk pengeluaran bertanda pensil untuk mengubah atau menghapus.',
              'Tap an expense with a pencil icon to edit or delete it.',
            ),
            style: AppTeks.inter(11, warna: AppColors.pudar),
          ),
        ],
      ),
    );
  }
}
