import 'package:flutter/material.dart';

import '../../../data/pemesanan_repository.dart';
import '../../../models/pemesanan.dart';
import '../../../models/status.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_teks.dart';
import '../../../widgets/tombol_utama.dart';
import '../../../utils/bahasa.dart';

/// Langkah 1 pembatalan: pilih alasan (muncul dari bawah layar).
/// Hasil: teks alasan, atau null kalau ditutup.
class LembarAlasanBatal extends StatefulWidget {
  const LembarAlasanBatal({super.key});

  @override
  State<LembarAlasanBatal> createState() => _LembarAlasanBatalState();
}

class _LembarAlasanBatalState extends State<LembarAlasanBatal> {
  String? _alasan;
  bool _belumPilih = false;
  final _catatan = TextEditingController();

  static const _lainnya = 'Alasan lainnya';

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (_alasan == null) {
      setState(() => _belumPilih = true);
      return;
    }
    final catatan = _catatan.text.trim();
    Navigator.pop(
      context,
      _alasan == _lainnya && catatan.isNotEmpty ? catatan : _alasan,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        // Ikut naik saat keyboard muncul.
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Kenapa ingin membatalkan?', 'Why do you want to cancel?'),
                style: AppTeks.judulBagian,
              ),
              const SizedBox(height: 4),
              Text(
                tr('Pilih salah satu alasan.', 'Choose one reason.'),
                style: AppTeks.jakarta(13, warna: AppColors.pudar),
              ),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: _alasan,
                onChanged: (v) => setState(() {
                  _alasan = v;
                  _belumPilih = false;
                }),
                child: Column(
                  children: [
                    for (final a in AturanPembatalan.pilihanAlasan)
                      RadioListTile<String>(
                        value: a,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(trNama(a), style: AppTeks.jakarta(14)),
                      ),
                  ],
                ),
              ),
              if (_alasan == _lainnya)
                TextField(
                  controller: _catatan,
                  maxLength: 120,
                  decoration: InputDecoration(
                    hintText: tr(
                      'Tulis alasanmu (opsional)',
                      'Write your reason (optional)',
                    ),
                  ),
                ),
              if (_belumPilih)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    tr(
                      'Pilih alasan pembatalan terlebih dahulu',
                      'Please choose a cancellation reason first',
                    ),
                    style: AppTeks.inter(12.5, warna: AppColors.bahaya),
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TombolUtama(
                  label: tr('Lanjut', 'Continue'),
                  gaya: GayaTombol.bahaya,
                  onPressed: _lanjut,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TombolUtama(
                  label: tr('Tidak Jadi', 'Never Mind'),
                  gaya: GayaTombol.garis,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Langkah 2 pembatalan: dialog konfirmasi. Hasil true = yakin batal.
Future<bool> konfirmasiPembatalan(
  BuildContext context,
  Pemesanan p,
  String alasan,
) async {
  final lunas = p.status == StatusPemesanan.aktif;
  final yakin = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded, color: AppColors.bahaya),
      title: Text(
        tr('Batalkan ${p.kodeBooking}?', 'Cancel ${p.kodeBooking}?'),
        textAlign: TextAlign.center,
        style: AppTeks.judulBagian,
      ),
      content: Text(
        '${tr('Alasan', 'Reason')}: ${trNama(alasan)}\n\n'
        '${lunas ? tr('E-tiket akan hangus dan tidak bisa dipakai. Pengembalian dana BELUM otomatis: hubungi Pusat Bantuan dengan kode booking ini.', 'The e-ticket will become void and unusable. Refunds are NOT automatic: contact the Help Center with this booking code.') : tr('Pesanan belum dibayar, jadi tidak ada dana yang ditarik.', 'The booking is unpaid, so no money was charged.')}'
        '\n\n${tr('Riwayat pesanan tetap tersimpan.', 'Your booking history is kept.')}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(tr('Tidak', 'No')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.bahaya),
          onPressed: () => Navigator.pop(context, true),
          child: Text(tr('Ya, Batalkan', 'Yes, Cancel')),
        ),
      ],
    ),
  );
  return yakin == true;
}
