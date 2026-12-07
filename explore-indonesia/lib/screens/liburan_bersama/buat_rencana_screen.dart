import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/liburan_bersama_repository.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/kolom_isian.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';

/// Halaman "Buat Rencana Baru".
/// Isian: nama rencana (wajib) dan tanggal perjalanan (boleh nanti).
/// Setelah berhasil, langsung membuka Detail Rencana supaya tautan
/// undangan bisa segera dibagikan.
class BuatRencanaScreen extends StatefulWidget {
  const BuatRencanaScreen({super.key});

  @override
  State<BuatRencanaScreen> createState() => _BuatRencanaScreenState();
}

class _BuatRencanaScreenState extends State<BuatRencanaScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  DateTime? _mulai;
  DateTime? _selesai;
  bool _memuat = false;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  String? _periksaNama(String? isi) {
    final teks = (isi ?? '').trim();
    if (teks.isEmpty) {
      return tr('Nama rencana wajib diisi.', 'Plan name is required.');
    }
    if (teks.length < 3) {
      return tr('Nama rencana minimal 3 huruf.', 'At least 3 characters.');
    }
    if (teks.length > 100) {
      return tr('Nama rencana maksimal 100 huruf.', 'At most 100 characters.');
    }
    return null;
  }

  Future<void> _pilihTanggal({required bool mulai}) async {
    final hariIni = DateTime.now();
    final awal = DateTime(hariIni.year, hariIni.month, hariIni.day);
    final batasBawah = mulai ? awal : (_mulai ?? awal);
    final sekarang = mulai ? _mulai : _selesai;
    final hasil = await showDatePicker(
      context: context,
      firstDate: batasBawah,
      lastDate: DateTime(hariIni.year + 3),
      initialDate: sekarang != null && !sekarang.isBefore(batasBawah)
          ? sekarang
          : batasBawah,
    );
    if (hasil == null) return;
    setState(() {
      if (mulai) {
        _mulai = hasil;
        // Tanggal selesai tidak boleh sebelum tanggal mulai.
        if (_selesai != null && _selesai!.isBefore(hasil)) _selesai = null;
      } else {
        _selesai = hasil;
      }
    });
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() => _memuat = true);
    try {
      final rencana = await LiburanBersamaRepository.instance.buat(
        nama: _nama.text,
        tanggalMulai: _mulai,
        tanggalSelesai: _selesai,
      );
      if (!mounted) return;
      tampilkanPesan(
        context,
        tr(
          'Rencana dibuat. Bagikan tautan undangannya ke temanmu!',
          'Plan created. Share the invite link with your friends!',
        ),
      );
      // Ganti halaman ini dengan Detail, jadi "kembali" menuju daftar.
      Navigator.pushReplacementNamed(
        context,
        Rute.detailLiburanBersama,
        arguments: rencana.id,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Buat Rencana Baru', 'New Trip Plan'))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppUkuran.tepiHalaman,
            8,
            AppUkuran.tepiHalaman,
            28,
          ),
          children: [
            KolomIsian(
              label: tr('Nama Rencana', 'Plan Name'),
              hint: tr('Contoh: Liburan ke Bali', 'Example: Bali Getaway'),
              controller: _nama,
              ikonAwal: Icons.luggage_outlined,
              validator: _periksaNama,
              textInputAction: TextInputAction.done,
              aktif: !_memuat,
            ),
            const SizedBox(height: 20),
            Text(
              tr('Tanggal Perjalanan (opsional)', 'Trip Dates (optional)'),
              style: AppTeks.jakarta(
                14,
                tebal: FontWeight.w600,
                warna: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _KotakTanggal(
                    label: tr('Mulai', 'Start'),
                    tanggal: _mulai,
                    onTap: _memuat ? null : () => _pilihTanggal(mulai: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KotakTanggal(
                    label: tr('Selesai', 'End'),
                    tanggal: _selesai,
                    onTap: _memuat ? null : () => _pilihTanggal(mulai: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'Tanggal bisa dikosongkan dulu dan ditentukan bersama nanti.',
                'You can leave dates empty and decide them together later.',
              ),
              style: AppTeks.kecil,
            ),
            const SizedBox(height: 28),
            TombolUtama(
              label: tr('Buat Rencana', 'Create Plan'),
              ikon: Icons.check_rounded,
              sedangMemuat: _memuat,
              onPressed: _simpan,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak pilih tanggal: "Mulai / 20 Des 2026" atau "Pilih tanggal".
class _KotakTanggal extends StatelessWidget {
  const _KotakTanggal({
    required this.label,
    required this.tanggal,
    required this.onTap,
  });

  final String label;
  final DateTime? tanggal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.putih,
          borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
          border: Border.all(color: AppColors.garis),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.primer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTeks.inter(11.5, warna: AppColors.pudar)),
                  Text(
                    tanggal == null
                        ? tr('Pilih tanggal', 'Pick a date')
                        : Format.tanggalPendek(tanggal!),
                    style: AppTeks.jakarta(
                      14,
                      tebal: FontWeight.w600,
                      warna: tanggal == null ? AppColors.pudar : AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
