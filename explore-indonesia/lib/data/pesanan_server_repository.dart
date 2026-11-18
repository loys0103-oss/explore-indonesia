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
  PesananServerRepository._() {
    // Ganti akun / keluar -> lupakan pesanan akun sebelumnya.
    AuthRepository.instance.addListener(_akunBerubah);
  }
  static final PesananServerRepository instance = PesananServerRepository._();

  /// true = Booking/Konfirmasi memakai server (aplikasi sungguhan).
  static bool pakaiApi = true;

  // ===================================================== Pesanan Saya (B)
  //   GET  /akun/pemesanan            -> semua pesanan milik saya
  //   GET  /akun/pemesanan/{id}       -> satu pesanan
  //   POST /akun/pemesanan/{id}/bayar -> "Saya sudah bayar"

  /// Status yang tampil di tab Aktif. Selain ini masuk tab Riwayat.
  static const statusAktif = {
    'Menunggu Pembayaran',
    'Menunggu Konfirmasi',
    'Dikonfirmasi',
  };

  List<PesananServer>? _daftar; // null = belum diambil
  int? _pemilik;
  Future<List<PesananServer>>? _sedangMuat;

  /// Pesanan terakhir yang diambil dari server (null = belum pernah).
  List<PesananServer>? get daftar => _daftar;

  void _akunBerubah() {
    final id = AuthRepository.instance.penggunaAktif?.id;
    if (id == _pemilik) return;
    _pemilik = id;
    _daftar = null;
  }

  /// Ambil semua pesanan milik pengguna yang login (terbaru dulu).
  /// Melempar [PemesananException] kalau gagal.
  Future<List<PesananServer>> muatSemua() {
    _akunBerubah();
    return _sedangMuat ??= () async {
      final pemilik = _pemilik;
      try {
        _pastikanMasuk();
        final dynamic json;
        try {
          json = await ApiClient.ambil('/akun/pemesanan');
        } on ApiException catch (e) {
          return await _gagal(e);
        }
        if (json is! List) {
          throw PemesananException(
            tr(
              'Jawaban server tidak bisa dibaca.',
              'The server response could not be read.',
            ),
          );
        }
        final hasil = [for (final baris in json) ?_pesananDariJawaban(baris)];
        if (_pemilik == pemilik) {
          _daftar = hasil;
          notifyListeners();
        }
        return hasil;
      } finally {
        _sedangMuat = null;
      }
    }();
  }

  /// Ambil satu pesanan terbaru dari server (mis. untuk melihat apakah
  /// admin sudah mengonfirmasi).
  Future<PesananServer> ambil(int id) async {
    _pastikanMasuk();
    final dynamic json;
    try {
      json = await ApiClient.ambil('/akun/pemesanan/$id');
    } on ApiException catch (e) {
      return _gagal(e);
    }
    return _simpanSatu(json);
  }

  /// Tombol "Saya sudah bayar": status menjadi "Menunggu Konfirmasi".
  Future<PesananServer> sudahBayar(int id) async {
    _pastikanMasuk();
    final dynamic json;
    try {
      json = await ApiClient.kirim('/akun/pemesanan/$id/bayar');
    } on ApiException catch (e) {
      return _gagal(e);
    }
    return _simpanSatu(json);
  }

  /// E-tiket pesanan (Bagian C). Server menolak (422) kalau pesanan belum
  /// Dikonfirmasi -> [PemesananException] berisi alasannya.
  Future<ETiketServer> ambilETiket(int id) async {
    _pastikanMasuk();
    final dynamic json;
    try {
      json = await ApiClient.ambil('/akun/pemesanan/$id/etiket');
    } on ApiException catch (e) {
      return _gagal(e);
    }
    if (json is! Map || (json['kode'] as String? ?? '').isEmpty) {
      throw PemesananException(
        tr(
          'Jawaban server tidak bisa dibaca.',
          'The server response could not be read.',
        ),
      );
    }
    return ETiketServer.fromJson(Map<String, dynamic>.from(json));
  }

  /// Kirim ulasan untuk pesanan yang Selesai (Bagian C). Ulasan masuk ke
  /// menu Ulasan admin dan tampil di aplikasi setelah admin menampilkannya.
  Future<PesananServer> kirimUlasan(
    int id, {
    required int rating,
    required String komentar,
  }) async {
    _pastikanMasuk();
    final dynamic json;
    try {
      json = await ApiClient.kirim('/akun/pemesanan/$id/ulasan', {
        'rating': rating,
        'komentar': komentar.trim(),
      });
    } on ApiException catch (e) {
      return _gagal(e);
    }
    return _simpanSatu(json);
  }

  PesananServer _simpanSatu(dynamic json) {
    final p = _pesananDariJawaban(json);
    if (p == null) {
      throw PemesananException(
        tr(
          'Jawaban server tidak bisa dibaca.',
          'The server response could not be read.',
        ),
      );
    }
    final d = _daftar;
    if (d != null) {
      final i = d.indexWhere((x) => x.id == p.id);
      _daftar = i < 0 ? [p, ...d] : ([...d]..[i] = p);
    }
    notifyListeners();
    return p;
  }

  /// Ambil daftar di belakang layar kalau belum pernah (untuk angka Profil).
  void _muatKalauBelum() {
    _akunBerubah();
    if (_daftar == null && _sedangMuat == null && _pemilik != null) {
      muatSemua().ignore();
    }
  }

  /// Jumlah pesanan di tab Aktif (angka di Profil).
  int get jumlahAktif {
    _muatKalauBelum();
    return _daftar?.where((p) => statusAktif.contains(p.status)).length ?? 0;
  }

  /// Banyaknya destinasi berbeda yang pesanannya sudah Selesai.
  int get jumlahDestinasiSelesai {
    _muatKalauBelum();
    return {
      for (final p in _daftar ?? const <PesananServer>[])
        if (p.status == 'Selesai') p.destinasi,
    }.length;
  }

  /// Lupakan isi memori (khusus tes).
  @visibleForTesting
  void bersihkan() {
    _daftar = null;
    _pemilik = null;
  }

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
    // Langsung masuk ke daftar Pesanan Saya (paling atas).
    final d = _daftar;
    if (d != null) _daftar = [pesanan, ...d];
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
