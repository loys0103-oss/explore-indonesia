import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/api_client.dart';
import '../../../data/liburan_bersama_repository.dart';
import '../../../models/liburan_bersama.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';
import '../../../widgets/pesan_singkat.dart';
import '../../../widgets/tombol_utama.dart';
import 'bantu_rencana.dart';

/// Membuka lembar bawah "Catat Pengeluaran".
///
/// - [lama] kosong  -> mencatat pengeluaran BARU.
/// - [lama] terisi  -> MENGUBAH pengeluaran itu (ada tombol Hapus juga).
///
/// Hasil: ringkasan biaya terbaru dari server, atau null kalau lembar
/// ditutup tanpa menyimpan.
Future<RingkasanBiayaBersama?> bukaLembarCatatPengeluaran(
  BuildContext context, {
  required Rencana rencana,
  required int idSaya,
  PengeluaranRencana? lama,
}) => showModalBottomSheet<RingkasanBiayaBersama>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColors.putih,
  showDragHandle: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) =>
      _LembarCatat(rencana: rencana, idSaya: idSaya, lama: lama),
);

class _LembarCatat extends StatefulWidget {
  const _LembarCatat({required this.rencana, required this.idSaya, this.lama});

  final Rencana rencana;
  final int idSaya;
  final PengeluaranRencana? lama;

  @override
  State<_LembarCatat> createState() => _LembarCatatState();
}

class _LembarCatatState extends State<_LembarCatat> {
  final _form = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: widget.lama?.judul ?? '');
  late final _jumlah = TextEditingController(
    text: widget.lama == null ? '' : '${widget.lama!.jumlah}',
  );
  late String _kategori = widget.lama?.kategori ?? 'Transportasi';
  late int _pembayarId = widget.lama?.pembayarId ?? widget.idSaya;
  late DateTime? _tanggal = widget.lama?.tanggal;
  bool _mengirim = false;

  bool get _modeUbah => widget.lama != null;

  @override
  void dispose() {
    _judul.dispose();
    _jumlah.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final r = widget.rencana;
    final awal = _tanggal ?? r.tanggalMulai ?? DateTime.now();
    final hasil = await showDatePicker(
      context: context,
      firstDate: DateTime(awal.year - 1),
      lastDate: DateTime(awal.year + 2),
      initialDate: awal,
    );
    if (hasil != null) setState(() => _tanggal = hasil);
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _mengirim = true);
    try {
      final hasil = await LiburanBersamaRepository.instance.simpanPengeluaran(
        widget.rencana.id,
        pengeluaranId: widget.lama?.id,
        judul: _judul.text,
        kategori: _kategori,
        jumlah: int.parse(_jumlah.text),
        pembayarId: _pembayarId,
        tanggal: _tanggal,
      );
      if (mounted) Navigator.pop(context, hasil);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  Future<void> _hapus() async {
    final lama = widget.lama!;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Hapus pengeluaran?', 'Delete expense?')),
        content: Text(
          tr(
            '"${lama.judul}" (${Format.rupiah(lama.jumlah)}) akan dihapus dan pembagian biaya dihitung ulang.',
            '"${lama.judul}" (${Format.rupiah(lama.jumlah)}) will be deleted and the split recalculated.',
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
            child: Text(tr('Hapus', 'Delete')),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    setState(() => _mengirim = true);
    try {
      final hasil = await LiburanBersamaRepository.instance.hapusPengeluaran(
        widget.rencana.id,
        lama.id,
      );
      if (mounted) Navigator.pop(context, hasil);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final anggota = widget.rencana.anggota;
    // Pembayar lama yang sudah keluar dari grup tetap bisa dipilih.
    final pembayarLuar =
        widget.lama != null &&
        !anggota.any((a) => a.penggunaId == widget.lama!.pembayarId);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _form,
            // Pesan merah langsung hilang begitu kolomnya diperbaiki.
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _modeUbah
                      ? tr('Ubah Pengeluaran', 'Edit Expense')
                      : tr('Catat Pengeluaran', 'Add Expense'),
                  style: AppTeks.judulBagian,
                ),
                const SizedBox(height: 16),

                // ---- Nama pengeluaran
                TextFormField(
                  controller: _judul,
                  enabled: !_mengirim,
                  maxLength: 100,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: tr('Untuk apa?', 'What for?'),
                    hintText: tr(
                      'Contoh: Sewa mobil 3 hari',
                      'Example: 3-day car rental',
                    ),
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? tr('Nama pengeluaran wajib diisi.', 'Please fill in a name.')
                      : null,
                ),
                const SizedBox(height: 8),

                // ---- Jumlah (angka saja, tanpa titik)
                TextFormField(
                  controller: _jumlah,
                  enabled: !_mengirim,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: tr('Jumlah (Rp)', 'Amount (IDR)'),
                    hintText: '1500000',
                    prefixText: 'Rp ',
                    helperText: int.tryParse(_jumlah.text) == null
                        ? tr('Tulis angka saja, tanpa titik.', 'Numbers only.')
                        : Format.rupiah(int.parse(_jumlah.text)),
                  ),
                  validator: (v) {
                    final n = int.tryParse(v ?? '');
                    if (n == null) {
                      return tr('Jumlah wajib diisi.', 'Please fill in the amount.');
                    }
                    if (n < 1) return tr('Jumlah minimal Rp1.', 'Minimum is Rp1.');
                    if (n > 1000000000) {
                      return tr('Jumlah terlalu besar.', 'Amount is too large.');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ---- Kategori
                _Judul(tr('Kategori', 'Category')),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in PengeluaranRencana.semuaKategori)
                      ChoiceChip(
                        avatar: Icon(ikonKategori(k), size: 18),
                        showCheckmark: false, // ikon kategori tetap terlihat
                        label: Text(labelKategori(k)),
                        selected: _kategori == k,
                        onSelected: _mengirim
                            ? null
                            : (_) => setState(() => _kategori = k),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // ---- Siapa yang membayar
                _Judul(tr('Siapa yang sudah membayar?', 'Who paid?')),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in anggota)
                      ChoiceChip(
                        label: Text(
                          a.penggunaId == widget.idSaya
                              ? tr('${a.nama} (saya)', '${a.nama} (me)')
                              : a.nama,
                        ),
                        selected: _pembayarId == a.penggunaId,
                        onSelected: _mengirim
                            ? null
                            : (_) => setState(() => _pembayarId = a.penggunaId),
                      ),
                    if (pembayarLuar)
                      ChoiceChip(
                        label: Text(widget.lama!.namaPembayar),
                        selected: _pembayarId == widget.lama!.pembayarId,
                        onSelected: _mengirim
                            ? null
                            : (_) => setState(
                                () => _pembayarId = widget.lama!.pembayarId,
                              ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // ---- Tanggal (opsional)
                _Judul(tr('Tanggal (opsional)', 'Date (optional)')),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _mengirim ? null : _pilihTanggal,
                        icon: const Icon(Icons.event_outlined),
                        label: Text(
                          _tanggal == null
                              ? tr('Pilih tanggal', 'Choose date')
                              : Format.tanggalPendek(_tanggal!),
                        ),
                      ),
                    ),
                    if (_tanggal != null)
                      IconButton(
                        tooltip: tr('Kosongkan tanggal', 'Clear date'),
                        onPressed: _mengirim
                            ? null
                            : () => setState(() => _tanggal = null),
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                TombolUtama(
                  label: _modeUbah
                      ? tr('Simpan Perubahan', 'Save Changes')
                      : tr('Simpan Pengeluaran', 'Save Expense'),
                  ikon: Icons.check_rounded,
                  sedangMemuat: _mengirim,
                  onPressed: _simpan,
                ),
                if (_modeUbah) ...[
                  const SizedBox(height: 10),
                  TombolUtama(
                    label: tr('Hapus Pengeluaran', 'Delete Expense'),
                    ikon: Icons.delete_outline_rounded,
                    gaya: GayaTombol.bahaya,
                    onPressed: _mengirim ? null : _hapus,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      teks,
      style: AppTeks.jakarta(13.5, tebal: FontWeight.w600, warna: AppColors.navy),
    ),
  );
}
