import './bahasa.dart';

/// Kumpulan "pemeriksa isian" formulir.
///
/// Aturan Flutter: validator mengembalikan
/// - teks pesan error  -> kalau isian SALAH (pesan tampil merah di bawah kotak)
/// - null              -> kalau isian sudah BENAR
class Validator {
  Validator._();

  static final _polaEmail = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  // Nomor HP Indonesia: diawali 08 atau +628 / 628, total 10-14 digit.
  static final _polaTelepon = RegExp(r'^(\+62|62|0)8\d{8,11}$');

  static String _bersihkanTelepon(String t) =>
      t.replaceAll(RegExp(r'[\s-]'), '');

  /// Isian tidak boleh kosong.
  static String? wajib(String? isi, String namaIsian) {
    if (isi == null || isi.trim().isEmpty) {
      return tr('$namaIsian wajib diisi', '$namaIsian is required');
    }
    return null;
  }

  static String? nama(String? isi) {
    final kosong = wajib(isi, tr('Nama lengkap', 'Full name'));
    if (kosong != null) return kosong;
    if (isi!.trim().length < 3) {
      return tr(
        'Nama lengkap minimal 3 huruf',
        'Full name must be at least 3 letters',
      );
    }
    return null;
  }

  static String? email(String? isi) {
    final kosong = wajib(isi, 'Email');
    if (kosong != null) return kosong;
    if (!_polaEmail.hasMatch(isi!.trim())) {
      return tr(
        'Format email belum benar, contoh: nama@email.com',
        'Invalid email format, e.g. name@email.com',
      );
    }
    return null;
  }

  static String? telepon(String? isi) {
    final kosong = wajib(isi, tr('Nomor telepon', 'Phone number'));
    if (kosong != null) return kosong;
    if (!_polaTelepon.hasMatch(_bersihkanTelepon(isi!.trim()))) {
      return tr(
        'Nomor telepon belum benar, contoh: 081234567890',
        'Invalid phone number, e.g. 081234567890',
      );
    }
    return null;
  }

  /// Untuk Login: boleh email ATAU nomor telepon.
  /// Kalau ada tanda "@", diperiksa sebagai email.
  static String? emailAtauTelepon(String? isi) {
    final kosong = wajib(
      isi,
      tr('Email atau nomor telepon', 'Email or phone number'),
    );
    if (kosong != null) return kosong;
    return isi!.contains('@') ? email(isi) : telepon(isi);
  }

  /// Untuk Login: cukup wajib diisi.
  static String? kataSandiLogin(String? isi) =>
      wajib(isi, tr('Kata sandi', 'Password'));

  /// Untuk Daftar: minimal 8 karakter.
  static String? kataSandiBaru(String? isi) {
    final kosong = wajib(isi, tr('Kata sandi', 'Password'));
    if (kosong != null) return kosong;
    if (isi!.length < 8) {
      return tr(
        'Kata sandi minimal 8 karakter',
        'Password must be at least 8 characters',
      );
    }
    return null;
  }

  /// Konfirmasi harus sama persis dengan kata sandi.
  static String? konfirmasiKataSandi(String? isi, String kataSandi) {
    final kosong = wajib(
      isi,
      tr('Konfirmasi kata sandi', 'Password confirmation'),
    );
    if (kosong != null) return kosong;
    if (isi != kataSandi) {
      return tr(
        'Konfirmasi kata sandi tidak sama',
        'Password confirmation does not match',
      );
    }
    return null;
  }
}
