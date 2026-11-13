import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../utils/validator.dart';
import '../../widgets/baris_tautan.dart';
import '../../widgets/kolom_isian.dart';
import '../../widgets/kotak_centang.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import '../../utils/bahasa.dart';

/// Halaman Daftar / Buat Akun (design/Daftar_Explore_Indonesia 1.png).
///
/// Tambahan dari instruksi (tidak ada di gambar desain, dibuat dengan gaya
/// yang sama): Konfirmasi Kata Sandi, centang persetujuan Ketentuan &
/// Privasi, dan link "Sudah punya akun? Masuk".
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _kunciForm = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _telepon = TextEditingController();
  final _kataSandi = TextEditingController();
  final _konfirmasi = TextEditingController();

  bool _setuju = false;
  bool _tampilkanErrorSetuju = false;
  bool _sedangMemuat = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _telepon, _kataSandi, _konfirmasi]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Kembali ke Login. Kalau halaman ini dibuka dari Login, cukup "pop".
  /// Kalau dibuka dari Onboarding (tidak ada halaman sebelumnya),
  /// ganti halaman ini dengan Login.
  void _keLogin() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, Rute.login);
    }
  }

  Future<void> _bukaKetentuan() async {
    // Halaman Ketentuan mengembalikan true kalau pengguna menekan
    // "Saya Mengerti" setelah mencentang persetujuan.
    // Catatan: jangan tulis pushNamed<bool>, karena halaman dari daftar
    // `routes` bertipe umum (dynamic) dan akan error saat diubah ke bool.
    final hasil = await Navigator.pushNamed(context, Rute.ketentuan);
    if (hasil == true && mounted) {
      setState(() {
        _setuju = true;
        _tampilkanErrorSetuju = false;
      });
    }
  }

  Future<void> _daftar() async {
    if (_sedangMemuat) return;
    FocusScope.of(context).unfocus();

    // Jalankan semua validator, termasuk pemeriksaan centang persetujuan.
    final isianBenar = _kunciForm.currentState!.validate();
    setState(() => _tampilkanErrorSetuju = !_setuju);
    if (!isianBenar || !_setuju) return;

    setState(() => _sedangMemuat = true);
    try {
      await AuthRepository.instance.daftar(
        nama: _nama.text,
        email: _email.text,
        telepon: _telepon.text,
        kataSandi: _kataSandi.text,
      );
      if (!mounted) return;
      tampilkanPesan(
        context,
        tr(
          'Akun berhasil dibuat. Silakan masuk.',
          'Account created. Please log in.',
        ),
      );
      // Ke Login dengan email sudah terisi, dan buang halaman lama.
      Navigator.pushNamedAndRemoveUntil(
        context,
        Rute.login,
        (_) => false,
        arguments: _email.text.trim(),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _sedangMemuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    const jarak = SizedBox(height: 16);

    return Scaffold(
      backgroundColor: AppColors.putih,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _kunciForm,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---- "‹ Kembali" ----
                  TextButton(
                    onPressed: _sedangMemuat ? null : _keLogin,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 40),
                      textStyle: AppTeks.jakarta(16, tebal: FontWeight.w700),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chevron_left, size: 22),
                        Text(tr('Kembali', 'Back')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Buat Akun', 'Create Account'),
                    style: AppTeks.jakarta(
                      32,
                      tebal: FontWeight.w800,
                      warna: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Daftar dan mulai temukan tempat menarik.',
                      'Sign up and start discovering great places.',
                    ),
                    style: AppTeks.jakarta(14.5, warna: AppColors.pudar),
                  ),
                  const SizedBox(height: 24),

                  // ---- Isian ----
                  KolomIsian(
                    label: tr('Nama Lengkap', 'Full Name'),
                    hint: tr('Masukkan nama lengkap', 'Enter your full name'),
                    controller: _nama,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: Validator.nama,
                    aktif: !_sedangMemuat,
                  ),
                  jarak,
                  KolomIsian(
                    label: 'Email',
                    hint: 'nama@email.com',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: Validator.email,
                    aktif: !_sedangMemuat,
                  ),
                  jarak,
                  KolomIsian(
                    label: tr('Nomor Telepon', 'Phone Number'),
                    hint: '08xxxxxxxxxx',
                    controller: _telepon,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    validator: Validator.telepon,
                    aktif: !_sedangMemuat,
                  ),
                  jarak,
                  KolomIsian(
                    label: tr('Kata Sandi', 'Password'),
                    hint: tr('Minimal 8 karakter', 'At least 8 characters'),
                    controller: _kataSandi,
                    kataSandi: true,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: Validator.kataSandiBaru,
                    aktif: !_sedangMemuat,
                  ),
                  jarak,
                  KolomIsian(
                    label: tr('Konfirmasi Kata Sandi', 'Confirm Password'),
                    hint: tr('Ulangi kata sandi', 'Repeat your password'),
                    controller: _konfirmasi,
                    kataSandi: true,
                    textInputAction: TextInputAction.done,
                    validator: (isi) =>
                        Validator.konfirmasiKataSandi(isi, _kataSandi.text),
                    onSubmitted: (_) => _daftar(),
                    aktif: !_sedangMemuat,
                  ),
                  const SizedBox(height: 18),

                  // ---- Persetujuan Ketentuan & Privasi ----
                  KotakCentang(
                    nilai: _setuju,
                    error: _tampilkanErrorSetuju,
                    onChanged: (v) => setState(() {
                      _setuju = v;
                      if (v) _tampilkanErrorSetuju = false;
                    }),
                    label: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          tr('Saya menyetujui ', 'I agree to the '),
                          style: AppTeks.jakarta(13.5),
                        ),
                        InkWell(
                          onTap: _sedangMemuat ? null : _bukaKetentuan,
                          child: Text(
                            tr('Ketentuan & Privasi', 'Terms & Privacy'),
                            style: AppTeks.jakarta(
                              13.5,
                              tebal: FontWeight.w700,
                              warna: AppColors.primer,
                            ).copyWith(decoration: TextDecoration.underline),
                          ),
                        ),
                        Text(
                          tr(' Explore Indonesia.', ' of Explore Indonesia.'),
                          style: AppTeks.jakarta(13.5),
                        ),
                      ],
                    ),
                  ),
                  if (_tampilkanErrorSetuju)
                    Padding(
                      padding: const EdgeInsets.only(left: 34, top: 2),
                      child: Text(
                        tr(
                          'Kamu harus menyetujui Ketentuan & Privasi untuk mendaftar',
                          'You must agree to the Terms & Privacy to sign up',
                        ),
                        style: AppTeks.inter(12, warna: AppColors.bahaya),
                      ),
                    ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    child: TombolUtama(
                      label: tr('Buat Akun', 'Create Account'),
                      sedangMemuat: _sedangMemuat,
                      onPressed: _daftar,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: BarisTautan(
                      pertanyaan: tr(
                        'Sudah punya akun?',
                        'Already have an account?',
                      ),
                      tautan: tr('Masuk', 'Log In'),
                      onTap: _sedangMemuat ? null : _keLogin,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
