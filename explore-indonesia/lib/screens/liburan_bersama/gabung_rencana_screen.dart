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
import '../../widgets/kartu_putih.dart';
import '../../widgets/kolom_isian.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import 'widgets/bantu_rencana.dart';

/// Halaman "Gabung ke Rencana".
/// arguments: kode undangan (String) — boleh kosong.
///
/// Dua cara masuk ke halaman ini:
/// 1. Membuka TAUTAN undangan (…/#/gabung/KODE): kode sudah terisi,
///    pratinjau grup langsung ditampilkan.
/// 2. Menekan "Gabung" di daftar rencana: pengguna mengetik kodenya dulu.
///
/// Belum login? Kode disimpan dulu (LiburanBersamaRepository.undanganTertunda),
/// pengguna diarahkan ke Login, lalu halaman ini dibuka lagi otomatis
/// setelah sampai di Beranda.
class GabungRencanaScreen extends StatefulWidget {
  const GabungRencanaScreen({super.key, this.kode});

  /// Kode dari tautan. Kalau kosong, dibaca dari arguments halaman.
  final String? kode;

  @override
  State<GabungRencanaScreen> createState() => _GabungRencanaScreenState();
}

class _GabungRencanaScreenState extends State<GabungRencanaScreen> {
  final _repo = LiburanBersamaRepository.instance;
  final _form = GlobalKey<FormState>();
  final _kode = TextEditingController();
  bool _sudahDibaca = false;
  bool _memuat = false;
  PratinjauUndangan? _pratinjau;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sudahDibaca) return;
    _sudahDibaca = true;
    final argumen = ModalRoute.of(context)?.settings.arguments;
    final kode = widget.kode ?? (argumen is String ? argumen : null);
    if (kode == null || kode.isEmpty) return;
    _kode.text = LiburanBersamaRepository.rapikanKode(kode);

    if (!AuthRepository.instance.sudahMasuk) {
      // Simpan kodenya, lalu minta login dulu.
      LiburanBersamaRepository.undanganTertunda = _kode.text;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        tampilkanPesan(
          context,
          tr(
            'Masuk dulu untuk bergabung ke rencana liburan.',
            'Log in first to join the trip plan.',
          ),
        );
        Navigator.pushNamedAndRemoveUntil(context, Rute.login, (_) => false);
      });
      return;
    }
    _cari();
  }

  @override
  void dispose() {
    _kode.dispose();
    super.dispose();
  }

  String? _periksaKode(String? isi) {
    final kode = LiburanBersamaRepository.rapikanKode(isi ?? '');
    if (kode.isEmpty) {
      return tr('Kode undangan wajib diisi.', 'Invite code is required.');
    }
    if (kode.length > 16) {
      return tr('Kode undangan terlalu panjang.', 'Invite code is too long.');
    }
    return null;
  }

  /// Ambil pratinjau grup dari kode yang diketik / dari tautan.
  Future<void> _cari() async {
    FocusScope.of(context).unfocus();
    if (_form.currentState != null && !_form.currentState!.validate()) return;
    setState(() {
      _memuat = true;
      _pratinjau = null;
    });
    try {
      final hasil = await _repo.lihatUndangan(_kode.text);
      if (!mounted) return;
      setState(() {
        _pratinjau = hasil;
        _memuat = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memuat = false);
      tampilkanPesan(
        context,
        e.kodeStatus == 404
            ? tr(
                'Kode undangan tidak ditemukan. Periksa lagi kodenya.',
                'Invite code not found. Please check the code.',
              )
            : e.pesan,
        gagal: true,
      );
    }
  }

  Future<void> _gabung() async {
    final p = _pratinjau;
    if (p == null) return;
    if (p.sudahAnggota) {
      _bukaDetail(p.id);
      return;
    }
    setState(() => _memuat = true);
    try {
      final rencana = await _repo.gabung(_kode.text);
      if (!mounted) return;
      tampilkanPesan(
        context,
        tr(
          'Kamu sudah bergabung ke "${rencana.nama}"!',
          'You joined "${rencana.nama}"!',
        ),
      );
      _bukaDetail(rencana.id);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _memuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  void _bukaDetail(int id) => Navigator.pushReplacementNamed(
    context,
    Rute.detailLiburanBersama,
    arguments: id,
  );

  @override
  Widget build(BuildContext context) {
    final p = _pratinjau;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Gabung ke Rencana', 'Join a Plan'))),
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
            Text(
              tr(
                'Masukkan kode undangan dari temanmu, atau buka tautan undangan yang mereka kirim.',
                'Enter the invite code from your friend, or open the invite link they sent.',
              ),
              style: AppTeks.jakarta(14, warna: AppColors.teks),
            ),
            const SizedBox(height: 16),
            KolomIsian(
              label: tr('Kode Undangan', 'Invite Code'),
              hint: tr('Contoh: K7P2QX9A', 'Example: K7P2QX9A'),
              controller: _kode,
              ikonAwal: Icons.vpn_key_outlined,
              validator: _periksaKode,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _cari(),
              aktif: !_memuat,
            ),
            const SizedBox(height: 12),
            TombolUtama(
              label: tr('Cari Rencana', 'Find Plan'),
              ikon: Icons.search_rounded,
              gaya: p == null ? GayaTombol.utama : GayaTombol.garis,
              sedangMemuat: _memuat && p == null,
              onPressed: _cari,
            ),
            if (p != null) ...[
              const SizedBox(height: 20),
              KartuPutih(
                judul: p.nama,
                ikonJudul: Icons.luggage_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Baris(
                      Icons.person_outline,
                      tr('Dibuat oleh ${p.pembuat}', 'Created by ${p.pembuat}'),
                    ),
                    _Baris(
                      Icons.calendar_today_outlined,
                      teksTanggalRencana(p.tanggalMulai, p.tanggalSelesai),
                    ),
                    _Baris(
                      Icons.people_alt_outlined,
                      teksJumlahAnggota(p.jumlahAnggota),
                    ),
                    const SizedBox(height: 14),
                    TombolUtama(
                      label: p.sudahAnggota
                          ? tr('Buka Rencana', 'Open Plan')
                          : tr('Gabung Sekarang', 'Join Now'),
                      ikon: p.sudahAnggota
                          ? Icons.arrow_forward
                          : Icons.group_add_outlined,
                      ikonDiKanan: p.sudahAnggota,
                      sedangMemuat: _memuat,
                      onPressed: _gabung,
                    ),
                    if (p.sudahAnggota) ...[
                      const SizedBox(height: 8),
                      Text(
                        tr(
                          'Kamu sudah menjadi anggota rencana ini.',
                          'You are already a member of this plan.',
                        ),
                        style: AppTeks.kecil,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.ikon, this.teks);
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(ikon, size: 16, color: AppColors.pudar),
          const SizedBox(width: 8),
          Expanded(
            child: Text(teks, style: AppTeks.inter(13, warna: AppColors.teks)),
          ),
        ],
      ),
    );
  }
}
