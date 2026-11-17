import 'package:flutter/foundation.dart';

import '../models/metode_pembayaran.dart';
import '../models/pesanan_server.dart';
import '../utils/bahasa.dart';
import 'api_client.dart';
import 'auth_repository.dart';
import 'pemesanan_repository.dart' show PemesananException;

/// "Petugas loket" pemesanan lewat API Laravel (Langkah 7).
///
/// Alamat (butuh token login, lihat backend-eksplore/routes/api.php):
///   POST /akun/pemesanan/hitung  -> rincian harga (tidak menyimpan)
///   POST /akun/pemesanan         -> membuat pesanan "Menunggu Pembayaran"
///
/// Harga, diskon promo, biaya admin, dan total SELALU dihitung server.
/// Aplikasi hanya mengirim pilihan pengguna.
///
/// [pakaiApi] = false dipakai tes otomatis lama (alur pemesanan lokal di
/// PemesananRepository, lihat test/flutter_test_config.dart).
class PesananServerRepository extends ChangeNotifier {
  PesananServerRepository._();
  static final PesananServerRepository instance = PesananServerRepository._();

  /// true = Booking/Konfirmasi memakai server (aplikasi sungguhan).
  static bool pakaiApi = true;

  Map<String, dynamic> _isiDasar({
    required int destinasiId,
    required int jumlah,
    required MetodePembayaran metode,
    String? kodePromo,
  }) {
    final idMetode = metode.idServer;
    if (idMetode == null) {
      throw PemesananException(
        tr(
          'Metode pembayaran ini belum tersambung ke server.',
          'This payment method is not connected to the server yet.',
        ),
      );
    }
    final kode = kodePromo?.trim() ?? '';
    return {
      'destinasi_id': destinasiId,
      'jumlah': jumlah,
      'metode_id': idMetode,
      if (kode.isNotEmpty) 'kode_promo': kode,
    };
  }

  void _pastikanMasuk() {
    if (!AuthRepository.instance.sudahMasuk || ApiClient.token == null) {
      throw PemesananException(
        tr(
          'Masuk ke akunmu dulu untuk memesan tiket.',
          'Please log in first to book tickets.',
        ),
      );
    }
  }

  /// Ubah error server jadi [PemesananException]. Token ditolak -> keluar.
  Future<Never> _gagal(ApiException e) async {
    if (e.kodeStatus == 401) {
      await AuthRepository.instance.akhiriSesi(e.pesan);
    }
    throw PemesananException(e.pesan);
  }

  /// Minta server menghitung rincian harga. Kode promo yang tidak bisa
  /// dipakai TIDAK membuat gagal: total dihitung tanpa promo dan alasannya
  /// ada di [RincianHarga.promoGalat].
  Future<RincianHarga> hitung({
    required int destinasiId,
    required int jumlah,
    required MetodePembayaran metode,
    String? kodePromo,
  }) async {
    _pastikanMasuk();
    final isi = _isiDasar(
      destinasiId: destinasiId,
      jumlah: jumlah,
      metode: metode,
      kodePromo: kodePromo,
    );
    final dynamic json;
    try {
      json = await ApiClient.kirim('/akun/pemesanan/hitung', isi);
    } on ApiException catch (e) {
      return _gagal(e);
    }
    try {
      return RincianHarga.fromJson(Map<String, dynamic>.from(json as Map));
    } catch (_) {
      throw PemesananException(
        tr(
          'Jawaban server tidak bisa dibaca.',
          'The server response could not be read.',
        ),
      );
    }
  }

  /// Buat pesanan di server. Hasilnya pesanan berstatus
  /// "Menunggu Pembayaran" yang langsung tampil di menu Pemesanan admin.
  /// Kode promo yang tidak bisa dipakai -> [PemesananException].
  Future<PesananServer> buat({
    required DrafPesananServer draf,
    required MetodePembayaran metode,
    String? kodePromo,
  }) async {
    _pastikanMasuk();
    final isi = {
      ..._isiDasar(
        destinasiId: draf.wisata.id,
        jumlah: draf.jumlahOrang,
        metode: metode,
        kodePromo: kodePromo,
      ),
      'tanggal': draf.tanggalApi,
      'nama': draf.namaPemesan.trim(),
      'hp': draf.teleponPemesan.trim(),
    };
    final dynamic json;
    try {
      json = await ApiClient.kirim('/akun/pemesanan', isi);
    } on ApiException catch (e) {
      return _gagal(e);
    }
    // Hanya dianggap BERHASIL kalau server benar-benar mengembalikan
    // pesanan yang tersimpan (punya id & kode booking). Jawaban lain
    // dianggap gagal, supaya aplikasi tidak pernah menampilkan sukses palsu.
    final pesanan = _pesananDariJawaban(json);
    if (pesanan == null) {
      throw PemesananException(
        tr(
          'Server tidak mengonfirmasi pesanan tersimpan. Periksa menu Pesanan sebelum memesan lagi.',
          'The server did not confirm the booking was saved. Check your bookings before booking again.',
        ),
      );
    }
    notifyListeners();
    return pesanan;
  }

  static PesananServer? _pesananDariJawaban(dynamic json) {
    if (json is! Map) return null;
    try {
      final p = PesananServer.fromJson(Map<String, dynamic>.from(json));
      return p.id > 0 && p.kode.isNotEmpty ? p : null;
    } catch (_) {
      return null; // bentuk jawaban tidak dikenal
    }
  }
}
