import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pengguna.dart';

/// "Buku catatan kecil" aplikasi yang disimpan di browser/HP.
///
/// Di Chrome, catatan ini disimpan di localStorage, jadi tetap ada
/// walaupun halaman di-refresh. Isinya hanya hal kecil:
/// - apakah onboarding sudah pernah dilihat
/// - data pengguna yang sedang masuk (kalau "Ingat saya" dicentang)
///
/// - token login dari server (kalau "Ingat saya" dicentang)
///
/// Kata sandi TIDAK PERNAH disimpan di sini.
class PenyimpananLokal {
  PenyimpananLokal._(); // tidak perlu dibuat objeknya, semua method static

  static const _kunciOnboarding = 'onboarding_selesai';
  static const _kunciSesi = 'sesi_pengguna';

  static SharedPreferences? _prefs;

  /// Wajib dipanggil sekali di main() sebelum aplikasi berjalan.
  static Future<void> siapkan() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static SharedPreferences get _p {
    final p = _prefs;
    if (p == null) {
      throw StateError('PenyimpananLokal.siapkan() belum dipanggil di main().');
    }
    return p;
  }

  // ---------- Onboarding ----------
  static bool get onboardingSelesai => _p.getBool(_kunciOnboarding) ?? false;

  static Future<void> tandaiOnboardingSelesai() =>
      _p.setBool(_kunciOnboarding, true);

  /// Hapus tanda "sudah melihat onboarding" (menu Profil > Lihat Ulang
  /// Perkenalan), sehingga Onboarding tampil lagi.
  static Future<void> resetOnboarding() => _p.remove(_kunciOnboarding);

  // ---------- Sesi pengguna ----------
  static Pengguna? ambilSesi() {
    final teks = _p.getString(_kunciSesi);
    if (teks == null) return null;
    try {
      return Pengguna.fromJson(jsonDecode(teks) as Map<String, dynamic>);
    } catch (_) {
      return null; // catatan rusak -> anggap belum masuk
    }
  }

  static Future<void> simpanSesi(Pengguna pengguna) =>
      _p.setString(_kunciSesi, jsonEncode(pengguna.toJson()));

  static Future<void> hapusSesi() async {
    await _p.remove(_kunciSesi);
    await _p.remove(_kunciToken);
  }

  // ---------- Token login dari server (Laravel Sanctum) ----------
  // Disimpan hanya kalau "Ingat saya" dicentang, supaya pengguna tetap
  // masuk setelah aplikasi dibuka ulang. Ikut terhapus saat keluar.
  static const _kunciToken = 'sesi_token_v1';

  static String? ambilToken() => _prefs?.getString(_kunciToken);

  static Future<void> simpanToken(String token) =>
      _p.setString(_kunciToken, token);

  // ---------- Catatan umum (pesanan, notifikasi, profil, preferensi) ----------
  // Dipakai repository selama API Laravel belum ada. Kalau penyimpanan belum
  // disiapkan (misal di sebagian tes), baca = null dan simpan diabaikan,
  // sehingga aplikasi tetap berjalan dengan data di memori saja.

  /// Apakah penyimpanan sudah siap dipakai?
  static bool get siap => _prefs != null;

  static String? bacaTeks(String kunci) => _prefs?.getString(kunci);

  /// Semua nama catatan yang tersimpan (dipakai untuk mencari id pengguna
  /// yang pernah dipakai, supaya akun baru tidak memakai id lama).
  static Set<String> get semuaKunci => _prefs?.getKeys() ?? const {};

  static Future<void> simpanTeks(String kunci, String isi) async {
    await _prefs?.setString(kunci, isi);
  }

  static Future<void> hapus(String kunci) async {
    await _prefs?.remove(kunci);
  }

  /// Baca catatan berbentuk JSON. Catatan rusak dianggap kosong.
  static Object? bacaJson(String kunci) {
    final teks = bacaTeks(kunci);
    if (teks == null) return null;
    try {
      return jsonDecode(teks);
    } catch (_) {
      return null;
    }
  }

  static Future<void> simpanJson(String kunci, Object isi) =>
      simpanTeks(kunci, jsonEncode(isi));
}
