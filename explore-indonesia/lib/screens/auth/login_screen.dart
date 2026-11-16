import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../utils/validator.dart';
import '../../widgets/baris_tautan.dart';
import '../../widgets/kolom_isian.dart';
import '../../widgets/kotak_centang.dart';
import '../../widgets/logo_aplikasi.dart';
import '../../widgets/pesan_singkat.dart';
import '../../widgets/tombol_utama.dart';
import '../../utils/bahasa.dart';

/// Halaman Login (design/Login_Explore_Indonesia 1.png).
///
/// Bisa menerima "arguments" berupa email (String) supaya kotak email
/// langsung terisi, misalnya setelah selesai mendaftar.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _kunciForm = GlobalKey<FormState>();
  final _identitas = TextEditingController();
  final _kataSandi = TextEditingController();
  final _auth = AuthRepository.instance;

  bool _ingatSaya = false;
  bool _sedangMemuat = false;
  bool _argumenSudahDibaca = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Baca email kiriman dari halaman Daftar (hanya sekali).
    if (!_argumenSudahDibaca) {
      _argumenSudahDibaca = true;
      final argumen = ModalRoute.of(context)?.settings.arguments;
      if (argumen is String) _identitas.text = argumen;
    }
  }

  @override
  void dispose() {
    _identitas.dispose();
    _kataSandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    // Cegah klik berulang saat proses masih berjalan.
    if (_sedangMemuat) return;
    // Tutup keyboard, lalu periksa semua isian.
    FocusScope.of(context).unfocus();
    if (!_kunciForm.currentState!.validate()) return;

    setState(() => _sedangMemuat = true);
    try {
      final pengguna = await _auth.masuk(
        identitas: _identitas.text,
        kataSandi: _kataSandi.text,
        ingatSaya: _ingatSaya,
      );
      if (!mounted) return;
      tampilkanPesan(
        context,
        tr(
          'Selamat datang kembali, ${pengguna.nama}!',
          'Welcome back, ${pengguna.nama}!',
        ),
      );
      // Hapus semua halaman sebelumnya, supaya tombol kembali
      // tidak membawa ke Login lagi.
      Navigator.pushNamedAndRemoveUntil(context, Rute.beranda, (_) => false);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _sedangMemuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
    }
  }

  void _lupaKataSandi() {
    tampilkanPesan(
      context,
      tr(
        'Atur ulang kata sandi belum tersedia. Hubungi Pusat Bantuan untuk bantuan.',
        'Password reset is not available yet. Contact the Help Center for assistance.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petunjuk = _auth.petunjukAkunContoh;

    return Scaffold(
      backgroundColor: AppColors.putih,
      body: SafeArea(
        // SingleChildScrollView = halaman bisa digulir, jadi tidak
        // "overflow" (kepotong) di layar kecil atau saat keyboard muncul.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Form(
            key: _kunciForm,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: LogoPin()),
                  const SizedBox(height: 16),
                  Text(
                    'Explore Indonesia',
                    textAlign: TextAlign.center,
                    style: AppTeks.jakarta(
                      28,
                      tebal: FontWeight.w800,
                      warna: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Selamat datang kembali!\nMasuk untuk mulai menjelajah',
                      'Welcome back!\nLog in to start exploring',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTeks.jakarta(
                      14.5,
                      warna: AppColors.pudar,
                      tinggiBaris: 1.5,
                    ),
                  ),
                  const SizedBox(height: 36),
                  KolomIsian(
                    label: tr(
                      'Email atau Nomor Telepon',
                      'Email or Phone Number',
                    ),
                    hint: tr(
                      'Masukkan email atau nomor telepon',
                      'Enter your email or phone number',
                    ),
                    controller: _identitas,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: Validator.emailAtauTelepon,
                    aktif: !_sedangMemuat,
                  ),
                  const SizedBox(height: 20),
                  KolomIsian(
                    label: tr('Kata Sandi', 'Password'),
                    hint: tr('Masukkan kata sandi', 'Enter your password'),
                    controller: _kataSandi,
                    kataSandi: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    validator: Validator.kataSandiLogin,
                    onSubmitted: (_) => _masuk(),
                    aktif: !_sedangMemuat,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: KotakCentang(
                          nilai: _ingatSaya,
                          onChanged: (v) => setState(() => _ingatSaya = v),
                          label: Text(
                            tr('Ingat saya', 'Remember me'),
                            style: AppTeks.jakarta(13.5),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _lupaKataSandi,
                        child: Text(tr('Lupa kata sandi?', 'Forgot password?')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TombolUtama(
                    label: 'Login',
                    sedangMemuat: _sedangMemuat,
                    onPressed: _masuk,
                  ),
                  const SizedBox(height: 20),
                  BarisTautan(
                    pertanyaan: tr('Belum punya akun?', 'No account yet?'),
                    tautan: tr('Daftar', 'Sign Up'),
                    onTap: _sedangMemuat
                        ? null
                        : () => Navigator.pushNamed(context, Rute.daftar),
                  ),
                  if (petunjuk != null) ...[
                    const SizedBox(height: 16),
                    _KotakModeLokal(petunjuk: petunjuk),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak info akun contoh selama aplikasi belum terhubung ke server.
class _KotakModeLokal extends StatelessWidget {
  const _KotakModeLokal({required this.petunjuk});
  final String petunjuk;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primerMuda,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(
                'Mode Lokal (belum terhubung server). Coba akun:\n$petunjuk',
                'Local Mode (not connected to a server). Try the account:\n$petunjuk',
              ),
              style: AppTeks.inter(12, warna: AppColors.teks),
            ),
          ),
        ],
      ),
    );
  }
}
