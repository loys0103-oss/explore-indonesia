import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/rencana_repository.dart';
import '../../../models/rencana_perjalanan.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';
import '../../../widgets/tombol_utama.dart';

/// Lembar dari bawah untuk mengatur SATU kunjungan:
/// hari kunjungan, perkiraan biaya transportasi & makan, dan catatan.
class LembarUbahKunjungan extends StatefulWidget {
  const LembarUbahKunjungan({
    super.key,
    required this.rencana,
    required this.kunjungan,
  });

  final RencanaPerjalanan rencana;
  final KunjunganRencana kunjungan;

  static Future<void> buka(
    BuildContext context, {
    required RencanaPerjalanan rencana,
    required KunjunganRencana kunjungan,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.putih,
    builder: (_) =>
        LembarUbahKunjungan(rencana: rencana, kunjungan: kunjungan),
  );

  @override
  State<LembarUbahKunjungan> createState() => _LembarUbahKunjunganState();
}

class _LembarUbahKunjunganState extends State<LembarUbahKunjungan> {
  late int _hari;
  late final TextEditingController _transportasi;
  late final TextEditingController _makan;
  late final TextEditingController _catatan;

  @override
  void initState() {
    super.initState();
    final k = widget.kunjungan;
    _hari = k.hari.clamp(1, widget.rencana.jumlahHari);
    _transportasi = TextEditingController(
      text: k.biayaTransportasi > 0 ? '${k.biayaTransportasi}' : '',
    );
    _makan = TextEditingController(
      text: k.biayaMakan > 0 ? '${k.biayaMakan}' : '',
    );
    _catatan = TextEditingController(text: k.catatan);
  }

  @override
  void dispose() {
    _transportasi.dispose();
    _makan.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    await RencanaRepository.instance.ubahKunjungan(
      widget.rencana.id,
      widget.kunjungan.salinDengan(
        hari: _hari,
        biayaTransportasi: int.tryParse(_transportasi.text) ?? 0,
        biayaMakan: int.tryParse(_makan.text) ?? 0,
        catatan: _catatan.text.trim(),
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rencana;
    final k = widget.kunjungan;
    final angkaSaja = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(k.namaWisata, style: AppTeks.judulBagian),
            const SizedBox(height: 4),
            Text(
              tr(
                'Tiket ${Format.rupiah(k.hargaTiket)} / orang (dari data destinasi)',
                'Ticket ${Format.rupiah(k.hargaTiket)} / person (from destination data)',
              ),
              style: AppTeks.kecil,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              key: const ValueKey('pilih-hari-kunjungan'),
              initialValue: _hari,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr('Hari kunjungan', 'Visit day'),
              ),
              items: [
                for (var h = 1; h <= r.jumlahHari; h++)
                  DropdownMenuItem(
                    value: h,
                    child: Text(
                      '${tr('Hari', 'Day')} $h • ${Format.tanggalPendek(r.tanggalHari(h))}',
                    ),
                  ),
              ],
              onChanged: (h) => setState(() => _hari = h ?? _hari),
            ),
            const SizedBox(height: 16),
            Text(
              tr(
                'Perkiraan biaya per orang',
                'Estimated cost per person',
              ),
              style: AppTeks.subjudul,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('isian-transportasi'),
                    controller: _transportasi,
                    keyboardType: TextInputType.number,
                    inputFormatters: angkaSaja,
                    decoration: InputDecoration(
                      labelText: tr('Transportasi', 'Transport'),
                      prefixText: 'Rp ',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: const ValueKey('isian-makan'),
                    controller: _makan,
                    keyboardType: TextInputType.number,
                    inputFormatters: angkaSaja,
                    decoration: InputDecoration(
                      labelText: tr('Makan', 'Meals'),
                      prefixText: 'Rp ',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('isian-catatan-kunjungan'),
              controller: _catatan,
              maxLines: 3,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr('Catatan', 'Notes'),
                hintText: tr(
                  'Contoh: berangkat jam 05.00, bawa jaket',
                  'Example: leave at 05.00, bring a jacket',
                ),
              ),
            ),
            const SizedBox(height: 16),
            TombolUtama(
              key: const ValueKey('simpan-kunjungan'),
              label: tr('Simpan', 'Save'),
              onPressed: _simpan,
            ),
          ],
        ),
      ),
    );
  }
}
