import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../models/pengguna.dart';

/// Akun yang didaftarkan di perangkat ini (selama belum ada API Laravel).
///
/// Kata sandi TIDAK disimpan. Yang disimpan hanya "sidik jari" (hash)
/// hasil PBKDF2-HMAC-SHA256 + garam (salt) acak per akun.
///
/// BATASAN KEAMANAN (penting dipahami):
/// - Data ini tersimpan di localStorage browser. Siapa pun yang memegang
///   perangkat / bisa menjalankan kode di halaman ini dapat membacanya.
/// - Hash membuat kata sandi tidak terbaca langsung, tetapi kata sandi
///   lemah tetap bisa ditebak dengan mencoba banyak kemungkinan.
/// - Ini BUKAN autentikasi server. Autentikasi yang aman (token, rate
///   limit, reset kata sandi, verifikasi email) harus dilakukan Laravel.
/// TODO: ganti dengan API Laravel (register/login di server).
class AkunLokal {
  const AkunLokal({
    required this.pengguna,
    required this.garam,
    required this.hash,
    required this.putaran,
  });

  final Pengguna pengguna;
  final String garam; // base64
  final String hash; // base64
  final int putaran;

  factory AkunLokal.buat(Pengguna pengguna, String kataSandi) {
    final garam = SandiLokal.garamBaru();
    return AkunLokal(
      pengguna: pengguna,
      garam: garam,
      hash: SandiLokal.hash(kataSandi, garam, SandiLokal.putaranBawaan),
      putaran: SandiLokal.putaranBawaan,
    );
  }

  bool cocok(String kataSandi) =>
      SandiLokal.samaPersis(SandiLokal.hash(kataSandi, garam, putaran), hash);

  factory AkunLokal.fromJson(Map<String, dynamic> json) => AkunLokal(
    pengguna: Pengguna.fromJson(
      Map<String, dynamic>.from(json['pengguna'] as Map),
    ),
    garam: json['garam'] as String,
    hash: json['hash'] as String,
    putaran: (json['putaran'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'pengguna': pengguna.toJson(),
    'garam': garam,
    'hash': hash,
    'putaran': putaran,
  };
}

/// Alat bantu hash kata sandi.
class SandiLokal {
  SandiLokal._();

  /// Jumlah putaran PBKDF2. Makin banyak makin lambat ditebak, tetapi juga
  /// makin lama saat login. 10.000 masih cepat di browser.
  static const putaranBawaan = 10000;

  static String garamBaru() {
    final acak = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => acak.nextInt(256)));
  }

  static String hash(String kataSandi, String garam, int putaran) =>
      base64Encode(
        pbkdf2Sha256(utf8.encode(kataSandi), base64Decode(garam), putaran),
      );

  /// PBKDF2-HMAC-SHA256 (RFC 8018), panjang hasil 32 byte.
  static List<int> pbkdf2Sha256(
    List<int> kataSandi,
    List<int> garam,
    int putaran,
  ) {
    final hmac = Hmac(sha256, kataSandi);
    var u = hmac.convert([...garam, 0, 0, 0, 1]).bytes;
    final hasil = List<int>.of(u);
    for (var i = 1; i < putaran; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < hasil.length; j++) {
        hasil[j] ^= u[j];
      }
    }
    return hasil;
  }

  /// Bandingkan dua teks tanpa berhenti di karakter pertama yang beda
  /// (supaya waktu perbandingan tidak membocorkan informasi).
  static bool samaPersis(String a, String b) {
    if (a.length != b.length) return false;
    var beda = 0;
    for (var i = 0; i < a.length; i++) {
      beda |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return beda == 0;
  }
}
