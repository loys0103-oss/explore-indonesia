import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/rencana_repository.dart';
import '../../../models/rencana_perjalanan.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';
import '../../../widgets/tombol_utama.dart';

/// Lembar dari bawah untuk MEMBUAT rencana baru atau MENGUBAH rencana.
///
///   final r = await LembarFormRencana.buka(context);            // baru
///   final r = await LembarFormRencana.buka(context, lama: r);   // ubah
///
/// Hasilnya rencana yang sudah disimpan, atau null kalau dibatalkan.
class LembarFormRencana extends StatefulWidget {
  const LembarFormRencana({super.key, this.lama});

  final RencanaPerjalanan? lama;

  static Future<RencanaPerjalanan?> buka(
    BuildContext context, {
    RencanaPerjalanan? lama,
  }) => showModalBottomSheet<RencanaPerjalanan>(
    context: context,
    isScrollControlled: true, // supaya tidak tertutup keyboard
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.putih,
    builder: (_) => LembarFormRencana(lama: lama),
  );

  @override
  State<LembarFormRencana> createState() => _LembarFormRencanaState();
}

class _LembarFormRencanaState extends State<LembarFormRencana> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _judul;
  late final TextEditingController _hari;
  late final TextEditingController _orang;
  late final TextEditingController _anggaran;
  late DateTime _tanggal;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    final r = widget.lama;
    _judul = TextEditingController(text: r?.judul ?? '');
    _hari = TextEditingController(text: '${r?.jumlahHari ?? 3}');
    _orang = TextEditingController(text: '${r?.jumlahOrang ?? 1}');
    _anggaran = TextEditingController(
      text: (r?.anggaranPerOrang ?? 0) > 0 ? '${r!.anggaranPerOrang}' : '',
    );
    final besok = DateTime.now().add(const Duration(days: 1));
    _tanggal = r?.tanggalMulai ?? DateTime(besok.year, besok.month, besok.day);
  }

  @override
  void dispose() {
    _judul.dispose();
    _hari.dispose();
    _orang.dispose();
    _anggaran.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final hariIni = DateTime.now();
    final awal = DateTime(hariIni.year, hariIni.month, hariIni.day);
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal.isBefore(awal) ? awal : _tanggal,
      // Rencana lama boleh tetap memakai tanggal lampau saat diubah.
      firstDate: _tanggal.isBefore(awal) ? _tanggal : awal,
      lastDate: DateTime(hariIni.year + 2, 12, 31),
      helpText: tr('Tanggal berangkat', 'Departure date'),
    );
    if (dipilih != null) setState(() => _tanggal = dipilih);
  }

  String? _cekAngka(String? isi, int min, int maks, String nama) {
    final n = int.tryParse(isi ?? '');
    if (n == null || n < min || n > maks) {
      return tr('$nama harus $min - $maks', '$nama must be $min - $maks');
    }
    return null;
  }

  Future<void> _simpan() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _menyimpan = true);
    final repo = RencanaRepository.instance;
    final hari = int.parse(_hari.text);
    final orang = int.parse(_orang.text);
    final anggaran = int.tryParse(_anggaran.text) ?? 0;
    final lama = widget.lama;
    RencanaPerjalanan hasil;
    if (lama == null) {
      hasil = await repo.buat(
        judul: _judul.text,
        tanggalMulai: _tanggal,
        jumlahHari: hari,
        jumlahOrang: orang,
        anggaranPerOrang: anggaran,
      );
    } else {
      hasil = lama.salinDengan(
        judul: _judul.text.trim(),
        tanggalMulai: _tanggal,
        jumlahHari: hari,
        jumlahOrang: orang,
        anggaranPerOrang: anggaran,
      );
      await repo.perbarui(hasil);
    }
    if (mounted) Navigator.pop(context, hasil);
  }

  @override
  Widget build(BuildContext context) {
    final ubah = widget.lama != null;
    final angkaSaja = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      // Geser isi ke atas saat keyboard muncul.
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ubah
                    ? tr('Ubah Rencana', 'Edit Plan')
                    : tr('Rencana Perjalanan Baru', 'New Trip Plan'),
                style: AppTeks.judulBagian,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('isian-judul-rencana'),
                controller: _judul,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 60,
                decoration: InputDecoration(
                  labelText: tr('Nama rencana', 'Plan name'),
                  hintText: tr(
                    'Contoh: Liburan Yogyakarta',
                    'Example: Yogyakarta holiday',
                  ),
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? tr('Nama rencana wajib diisi', 'Plan name is required')
                    : null,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('pilih-tanggal-rencana'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  alignment: Alignment.centerLeft,
                ),
                onPressed: _pilihTanggal,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  '${tr('Berangkat', 'Departure')}: ${Format.tanggal(_tanggal)}',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('isian-hari-rencana'),
                      controller: _hari,
                      keyboardType: TextInputType.number,
                      inputFormatters: angkaSaja,
                      decoration: InputDecoration(
                        labelText: tr('Jumlah hari', 'Number of days'),
                      ),
                      validator: (v) => _cekAngka(
                        v,
                        1,
                        RencanaPerjalanan.maksHari,
                        tr('Jumlah hari', 'Days'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('isian-orang-rencana'),
                      controller: _orang,
                      keyboardType: TextInputType.number,
                      inputFormatters: angkaSaja,
                      decoration: InputDecoration(
                        labelText: tr('Jumlah orang', 'Travelers'),
                      ),
                      validator: (v) => _cekAngka(
                        v,
                        1,
                        RencanaPerjalanan.maksOrang,
                        tr('Jumlah orang', 'Travelers'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('isian-anggaran-rencana'),
                controller: _anggaran,
                keyboardType: TextInputType.number,
                inputFormatters: angkaSaja,
                decoration: InputDecoration(
                  labelText: tr(
                    'Anggaran per orang (opsional)',
                    'Budget per person (optional)',
                  ),
                  hintText: tr('Contoh: 1000000', 'Example: 1000000'),
                  prefixText: 'Rp ',
                  helperText: tr(
                    'Dalam rupiah, tanpa titik',
                    'In rupiah, without dots',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TombolUtama(
                key: const ValueKey('simpan-rencana'),
                label: ubah
                    ? tr('Simpan Perubahan', 'Save Changes')
                    : tr('Buat Rencana', 'Create Plan'),
                sedangMemuat: _menyimpan,
                onPressed: _menyimpan ? null : _simpan,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
