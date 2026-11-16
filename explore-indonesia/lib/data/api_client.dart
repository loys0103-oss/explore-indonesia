import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/bahasa.dart';

/// Kesalahan saat menghubungi API Laravel (server mati, alamat salah, dsb).
/// [pesan] sudah berupa kalimat yang bisa langsung ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(this.pesan, {this.kodeStatus});

  final String pesan;

  /// Kode HTTP dari server (mis. 404, 422, 500). Kosong kalau server
  /// tidak bisa dihubungi sama sekali.
  final int? kodeStatus;

  @override
  String toString() => 'ApiException($kodeStatus): $pesan';
}

/// "Kurir" yang mengantar permintaan ke API Laravel dan membawa pulang
/// jawabannya. Semua repository memakai kurir yang sama, jadi alamat server
/// dan cara menangani error cukup diatur di satu tempat.
///
/// Alamat server bawaan: http://127.0.0.1:8000/api
/// (sama dengan `php artisan serve`). Bisa diganti saat menjalankan aplikasi:
///   flutter run -d chrome --dart-define=API_URL=http://alamat-lain/api
class ApiClient {
  ApiClient._();

  /// Alamat dasar API (tanpa garis miring di akhir).
  static const alamatDasar = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  /// Batas waktu menunggu jawaban server.
  static const batasWaktu = Duration(seconds: 20);

  /// Pengirim permintaan. Di tes diganti dengan pengirim palsu
  /// (`MockClient`) supaya tes tidak butuh server sungguhan.
  static http.Client klien = http.Client();

  /// GET [jalur], mis. `ambil('/destinasi')`. Hasil: JSON yang sudah dibaca
  /// (List atau Map). Melempar [ApiException] kalau gagal.
  static Future<dynamic> ambil(String jalur) async {
    final alamat = Uri.parse('$alamatDasar$jalur');
    final http.Response jawaban;
    try {
      jawaban = await klien
          .get(alamat, headers: const {'Accept': 'application/json'})
          .timeout(batasWaktu);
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

    if (jawaban.statusCode < 200 || jawaban.statusCode >= 300) {
      throw ApiException(
        jawaban.statusCode == 404
            ? tr('Data tidak ditemukan di server.', 'Data not found on the server.')
            : tr(
                'Server sedang bermasalah (kode ${jawaban.statusCode}).',
                'The server ran into a problem (code ${jawaban.statusCode}).',
              ),
        kodeStatus: jawaban.statusCode,
      );
    }

    try {
      // utf8.decode supaya huruf seperti "±" dan "–" terbaca benar.
      return jsonDecode(utf8.decode(jawaban.bodyBytes));
    } on FormatException {
      throw ApiException(
        tr('Jawaban server tidak bisa dibaca.', 'The server response could not be read.'),
        kodeStatus: jawaban.statusCode,
      );
    }
  }
}
