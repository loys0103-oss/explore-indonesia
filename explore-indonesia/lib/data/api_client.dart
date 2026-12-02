import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/bahasa.dart';

/// Kesalahan saat menghubungi API Laravel (server mati, alamat salah, dsb).
/// [pesan] sudah berupa kalimat yang bisa langsung ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(this.pesan, {this.kodeStatus});

  final String pesan;

  /// Kode HTTP dari server (mis. 401, 404, 422, 500). Kosong kalau server
  /// tidak bisa dihubungi sama sekali.
  final int? kodeStatus;

  /// Token login ditolak server (tidak berlaku / akun diblokir).
  bool get sesiDitolak => kodeStatus == 401 || kodeStatus == 403;

  @override
  String toString() => 'ApiException($kodeStatus): $pesan';
}

/// "Kurir" yang mengantar permintaan ke API Laravel dan membawa pulang
/// jawabannya. Semua repository memakai kurir yang sama, jadi alamat server
/// dan cara menangani error cukup diatur di satu tempat.
///
/// Alamat server OTOMATIS mengikuti alamat yang sedang membuka aplikasi,
/// dengan port 8000 (port `php artisan serve`):
/// - dibuka di laptop  http://localhost:8080     -> API http://localhost:8000/api
/// - dibuka di HP      http://192.168.1.5:8080   -> API http://192.168.1.5:8000/api
/// Jadi alamat IP laptop tidak perlu ditulis di kode.
///
/// Masih bisa diganti manual saat menjalankan aplikasi:
///   flutter run -d chrome --dart-define=API_URL=http://alamat-lain/api
class ApiClient {
  ApiClient._();

  /// Port Laravel (`php artisan serve --port=8000`).
  static const portServer = 8000;

  /// Alamat dari `--dart-define=API_URL=...` (kosong = otomatis).
  static const _alamatManual = String.fromEnvironment('API_URL');

  /// Alamat dasar API (tanpa garis miring di akhir).
  static String get alamatDasar =>
      _alamatManual.isNotEmpty ? _alamatManual : alamatOtomatis(Uri.base);

  /// Alamat API untuk [halaman] = alamat yang sedang membuka aplikasi
  /// (di web: `Uri.base`, mis. http://192.168.1.5:8080/#/beranda).
  /// Kalau tidak ada host-nya (mis. saat tes, bukan di browser), dipakai
  /// 127.0.0.1 seperti sebelumnya.
  static String alamatOtomatis(Uri halaman) {
    var host = halaman.host;
    if (host.isEmpty) host = '127.0.0.1';
    // Alamat IPv6 (mis. ::1) harus ditulis di dalam kurung siku.
    if (host.contains(':')) host = '[$host]';
    // Selalu http, karena `php artisan serve` tidak memakai https.
    return 'http://$host:$portServer/api';
  }

  /// Batas waktu menunggu jawaban server.
  static const batasWaktu = Duration(seconds: 20);

  /// Pengirim permintaan. Di tes diganti dengan pengirim palsu
  /// (`MockClient`) supaya tes tidak butuh server sungguhan.
  static http.Client klien = http.Client();

  /// Token login (Laravel Sanctum) milik pengguna yang sedang masuk.
  /// Diatur oleh AuthRepository. Kalau terisi, ikut dikirim di setiap
  /// permintaan lewat header `Authorization: Bearer <token>`.
  static String? token;

  /// GET [jalur], mis. `ambil('/destinasi')`. Hasil: JSON yang sudah dibaca
  /// (List atau Map). Melempar [ApiException] kalau gagal.
  static Future<dynamic> ambil(String jalur) => _minta('GET', jalur);

  /// POST [jalur] dengan [isi] (dikirim sebagai JSON).
  static Future<dynamic> kirim(String jalur, [Map<String, dynamic>? isi]) =>
      _minta('POST', jalur, isi);

  /// PUT [jalur] dengan [isi] (dikirim sebagai JSON).
  static Future<dynamic> ubah(String jalur, Map<String, dynamic> isi) =>
      _minta('PUT', jalur, isi);

  /// DELETE [jalur], mis. `hapus('/akun/favorit/3')`.
  static Future<dynamic> hapus(String jalur) => _minta('DELETE', jalur);

  static Future<dynamic> _minta(
    String metode,
    String jalur, [
    Map<String, dynamic>? isi,
  ]) async {
    final alamat = Uri.parse('$alamatDasar$jalur');
    final kepala = <String, String>{
      'Accept': 'application/json',
      if (isi != null) 'Content-Type': 'application/json; charset=utf-8',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final permintaan = http.Request(metode, alamat)..headers.addAll(kepala);
    if (isi != null) permintaan.bodyBytes = utf8.encode(jsonEncode(isi));

    final http.Response jawaban;
    try {
      jawaban = await http.Response.fromStream(
        await klien.send(permintaan).timeout(batasWaktu),
      ).timeout(batasWaktu);
    } on TimeoutException {
      throw ApiException(
        tr(
          'Server terlalu lama menjawab. Coba lagi sebentar lagi.',
          'The server took too long to respond. Please try again shortly.',
        ),
      );
    } catch (_) {
      // Server mati, alamat salah, atau diblokir browser (CORS).
      throw ApiException(
        tr(
          'Tidak bisa terhubung ke server. Pastikan server Laravel sedang berjalan.',
          'Unable to connect to the server. Make sure the Laravel server is running.',
        ),
      );
    }

    dynamic json;
    try {
      // utf8.decode supaya huruf seperti "±" dan "–" terbaca benar.
      json = jawaban.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(jawaban.bodyBytes));
    } on FormatException {
      json = null;
      if (jawaban.statusCode >= 200 && jawaban.statusCode < 300) {
        throw ApiException(
          tr(
            'Jawaban server tidak bisa dibaca.',
            'The server response could not be read.',
          ),
          kodeStatus: jawaban.statusCode,
        );
      }
    }

    if (jawaban.statusCode < 200 || jawaban.statusCode >= 300) {
      throw ApiException(
        _pesanGagal(jawaban.statusCode, json),
        kodeStatus: jawaban.statusCode,
      );
    }
    return json;
  }

  /// Kalimat error untuk ditampilkan, berdasarkan kode dari server.
  static String _pesanGagal(int kode, dynamic json) {
    // 422 = isian ditolak. Laravel mengirim {"errors": {"email": ["..."]}};
    // yang ditampilkan pesan pertama (sudah berbahasa Indonesia).
    if (kode == 422 && json is Map && json['errors'] is Map) {
      for (final daftar in (json['errors'] as Map).values) {
        if (daftar is List && daftar.isNotEmpty) return '${daftar.first}';
      }
    }
    final pesanServer = json is Map && json['message'] is String
        ? json['message'] as String
        : null;
    switch (kode) {
      case 401:
        return tr(
          'Sesi login sudah berakhir. Silakan masuk lagi.',
          'Your login session has ended. Please log in again.',
        );
      case 403:
        return pesanServer ??
            tr('Akses ditolak server.', 'Access denied by the server.');
      case 404:
        return tr(
          'Data tidak ditemukan di server.',
          'Data not found on the server.',
        );
      case 429:
        return tr(
          'Terlalu banyak percobaan. Tunggu 1 menit, lalu coba lagi.',
          'Too many attempts. Wait 1 minute, then try again.',
        );
      case 422:
        return pesanServer ??
            tr('Isian ditolak server.', 'The server rejected the input.');
      default:
        return tr(
          'Server sedang bermasalah (kode $kode).',
          'The server ran into a problem (code $kode).',
        );
    }
  }
}
