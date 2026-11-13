import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/auth_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/validator.dart';
import '../../widgets/avatar_pengguna.dart';
import '../../widgets/kolom_isian.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import '../../utils/bahasa.dart';

/// Halaman Edit Profil.
///
/// - Nama & nomor telepon bisa diubah (dengan validasi).
/// - Foto dipilih dari komputer (paket image_picker), dikecilkan lalu
///   disimpan di browser sehingga tetap ada setelah refresh.
/// - Email TIDAK bisa diubah di sini, karena mengganti email login butuh
///   verifikasi dari server (belum tersedia).
/// - Perubahan baru disimpan saat "Simpan" ditekan; "Batal" membuang semua.
class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key});

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  final _auth = AuthRepository.instance;
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: _auth.penggunaAktif?.nama);
  late final _email = TextEditingController(text: _auth.penggunaAktif?.email);
  late final _telepon = TextEditingController(
    text: _auth.penggunaAktif?.telepon,
  );

  Uint8List? _fotoBaru; // foto yang baru dipilih (belum disimpan)
  bool _hapusFoto = false;
  bool _memuat = false;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _telepon.dispose();
    super.dispose();
  }

  Uint8List? get _fotoTampil =>
      _fotoBaru ?? (_hapusFoto ? null : _auth.fotoProfil);

  Future<void> _pilihFoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        // Dikecilkan supaya muat di penyimpanan browser.
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return; // pengguna menutup jendela pilih file
      final byte = await file.readAsBytes();
      if (!mounted) return;
      if (byte.length > AuthRepository.ukuranFotoMaks) {
        tampilkanPesan(
          context,
          tr(
            'Ukuran foto terlalu besar. Pilih foto di bawah 1,5 MB.',
            'Photo is too large. Choose a photo under 1.5 MB.',
          ),
          gagal: true,
        );
        return;
      }
      setState(() {
        _fotoBaru = byte;
        _hapusFoto = false;
      });
    } catch (_) {
      if (mounted) {
        tampilkanPesan(
          context,
          tr('Foto tidak bisa dibuka.', 'The photo could not be opened.'),
          gagal: true,
        );
      }
    }
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _memuat = true);
    try {
      await _auth.perbaruiProfil(nama: _nama.text, telepon: _telepon.text);
      if (_fotoBaru != null) {
        await _auth.simpanFoto(_fotoBaru!);
      } else if (_hapusFoto) {
        await _auth.hapusFoto();
      }
      if (!mounted) return;
      tampilkanPesan(context, tr('Profil berhasil disimpan', 'Profile saved'));
      Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _memuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final foto = _fotoTampil;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Edit Profil', 'Edit Profile'))),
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
            Center(
              child: AvatarPengguna(
                nama: _nama.text.isEmpty ? '?' : _nama.text,
                fotoByte: foto,
                ukuran: 104,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _memuat ? null : _pilihFoto,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: Text(
                    foto == null
                        ? tr('Pilih Foto', 'Choose Photo')
                        : tr('Ganti Foto', 'Change Photo'),
                  ),
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    // Tema bawaan membuat tombol garis selebar layar;
                    // di dalam Row lebarnya harus mengikuti isi.
                    minimumSize: const Size(0, 42),
                  ),
                ),
                if (foto != null) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _memuat
                        ? null
                        : () => setState(() {
                            _fotoBaru = null;
                            _hapusFoto = true;
                          }),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(tr('Hapus Foto', 'Remove Photo')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.bahaya,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                tr(
                  'Format JPG/PNG, otomatis dikecilkan.',
                  'JPG/PNG format, resized automatically.',
                ),
                style: AppTeks.kecil,
              ),
            ),
            const SizedBox(height: 20),
            KolomIsian(
              label: tr('Nama Lengkap', 'Full Name'),
              controller: _nama,
              ikonAwal: Icons.person_outline,
              validator: Validator.nama,
              textInputAction: TextInputAction.next,
              aktif: !_memuat,
            ),
            const SizedBox(height: 16),
            KolomIsian(
              label: 'Email',
              controller: _email,
              ikonAwal: Icons.lock_outline,
              aktif: false,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                tr(
                  'Email login tidak bisa diubah di aplikasi karena perlu verifikasi dari server.',
                  'The login email cannot be changed in the app because it requires server verification.',
                ),
                style: AppTeks.inter(12, warna: AppColors.pudar),
              ),
            ),
            const SizedBox(height: 16),
            KolomIsian(
              label: tr('Nomor Telepon', 'Phone Number'),
              controller: _telepon,
              ikonAwal: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: Validator.telepon,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _simpan(),
              aktif: !_memuat,
            ),
            const SizedBox(height: 28),
            TombolUtama(
              label: tr('Simpan Perubahan', 'Save Changes'),
              ikon: Icons.check_rounded,
              sedangMemuat: _memuat,
              onPressed: _simpan,
            ),
            const SizedBox(height: 10),
            TombolUtama(
              label: tr('Batal', 'Cancel'),
              gaya: GayaTombol.garis,
              onPressed: _memuat ? null : () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
