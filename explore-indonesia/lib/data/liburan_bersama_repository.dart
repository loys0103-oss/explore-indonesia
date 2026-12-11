import 'package:flutter/foundation.dart';

import '../models/liburan_bersama.dart';
import 'api_client.dart';

/// "Petugas" fitur Rencana Liburan Bersama: semua permintaan ke
/// /api/akun/rencana lewat sini (butuh login, token dikirim ApiClient).
///
/// Repository ini memberi kabar ([notifyListeners]) setiap kali ada grup
/// dibuat, diikuti, dihapus, atau ditinggalkan, supaya halaman daftar
/// otomatis memuat ulang.
///
/// Kesalahan dari server dilempar sebagai [ApiException] (pesannya sudah
/// berbahasa Indonesia), jadi halaman cukup menampilkannya.
class LiburanBersamaRepository extends ChangeNotifier {
  LiburanBersamaRepository._();
  static final LiburanBersamaRepository instance = LiburanBersamaRepository._();

  // ================================================== tautan undangan

  /// Kode undangan dari tautan yang dibuka SEBELUM pengguna login.
  /// Disimpan dulu di sini, lalu dibuka otomatis setelah sampai di Beranda.
  static String? undanganTertunda;

  /// Alamat halaman gabung di aplikasi, mis. '/gabung/K7P2QX9A'.
  static const awalanGabung = '/gabung/';

  /// Ambil kode dari alamat '/gabung/K7P2QX9A'. Bukan alamat gabung -> null.
  static String? kodeDariAlamat(String? alamat) {
    if (alamat == null || !alamat.startsWith(awalanGabung)) return null;
    final kode = rapikanKode(alamat.substring(awalanGabung.length));
    return kode.isEmpty ? null : kode;
  }

  /// "k7p2 qx9a" -> "K7P2QX9A" (spasi dibuang, huruf dibesarkan).
  static String rapikanKode(String kode) =>
      kode.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();

  /// Alamat publik aplikasi (kalau sudah di-online-kan), mis.
  ///   flutter run -d chrome --dart-define=URL_APLIKASI=https://exploreindonesia.id
  /// Kosong = belum ada alamat publik.
  static const urlAplikasi = String.fromEnvironment('URL_APLIKASI');

  /// Tautan undangan lengkap, mis. https://exploreindonesia.id/#/gabung/K7P2QX9A
  ///
  /// Hanya dibuat kalau aplikasi punya alamat yang bisa dibuka teman:
  /// [urlAplikasi] diisi, atau aplikasi sedang dibuka dari alamat internet.
  /// Kalau aplikasi masih berjalan di komputer sendiri (localhost), hasilnya
  /// null: tautan localhost tidak bisa dibuka orang lain, jadi undangan
  /// cukup berisi KODE.
  static String? tautanUndangan(String kode, {Uri? alamatAplikasi}) {
    if (urlAplikasi.isNotEmpty) {
      final dasar = urlAplikasi.endsWith('/') ? urlAplikasi : '$urlAplikasi/';
      return '$dasar#$awalanGabung$kode';
    }
    final dasar = alamatAplikasi ?? Uri.base;
    if (!dasar.hasAuthority || _alamatLokal(dasar.host)) return null;
    return '${dasar.origin}${dasar.path}#$awalanGabung$kode';
  }

  static bool _alamatLokal(String host) =>
      host == 'localhost' ||
      host == '127.0.0.1' ||
      host == '[::1]' ||
      host.endsWith('.localhost');

  // ================================================== API

  /// Semua grup yang saya ikuti, terbaru dulu.
  Future<List<Rencana>> ambilDaftar() async {
    final json = await ApiClient.ambil('/akun/rencana') as List;
    return [for (final j in json) Rencana.dariJson(j as Map<String, dynamic>)];
  }

  /// Detail satu grup (beserta anggota).
  Future<Rencana> ambil(int id) async =>
      Rencana.dariJson(await ApiClient.ambil('/akun/rencana/$id'));

  /// Membuat grup baru. Tanggal boleh kosong.
  Future<Rencana> buat({
    required String nama,
    DateTime? tanggalMulai,
    DateTime? tanggalSelesai,
  }) async {
    final json = await ApiClient.kirim('/akun/rencana', {
      'nama': nama.trim(),
      'tanggal_mulai': _teksTanggal(tanggalMulai),
      'tanggal_selesai': _teksTanggal(tanggalSelesai),
    });
    notifyListeners();
    return Rencana.dariJson(json as Map<String, dynamic>);
  }

  /// Pratinjau undangan sebelum bergabung.
  Future<PratinjauUndangan> lihatUndangan(String kode) async =>
      PratinjauUndangan.dariJson(
        await ApiClient.ambil(
          '/akun/rencana/undangan/${Uri.encodeComponent(rapikanKode(kode))}',
        ),
      );

  /// Bergabung lewat kode undangan. Sudah anggota -> tetap berhasil.
  Future<Rencana> gabung(String kode) async {
    final json = await ApiClient.kirim('/akun/rencana/gabung', {
      'kode': rapikanKode(kode),
    });
    notifyListeners();
    return Rencana.dariJson(json as Map<String, dynamic>);
  }

  /// Menghapus grup beserta isinya (hanya pembuat).
  Future<void> hapus(int id) async {
    await ApiClient.hapus('/akun/rencana/$id');
    notifyListeners();
  }

  /// Keluar dari grup (pembuat tidak bisa; hapus saja grupnya).
  Future<void> keluar(int id) async {
    await ApiClient.kirim('/akun/rencana/$id/keluar');
    notifyListeners();
  }

  // ================================================== usulan & voting

  /// Semua usulan destinasi di grup ini, suara terbanyak dulu.
  Future<List<UsulanDestinasi>> ambilUsulan(int rencanaId) async {
    final json = await ApiClient.ambil('/akun/rencana/$rencanaId/usulan') as List;
    return [
      for (final j in json) UsulanDestinasi.dariJson(j as Map<String, dynamic>),
    ];
  }

  /// Mengusulkan destinasi (catatan boleh kosong).
  Future<UsulanDestinasi> usulkan(
    int rencanaId, {
    required int destinasiId,
    String? catatan,
  }) async {
    final teks = catatan?.trim();
    final json = await ApiClient.kirim('/akun/rencana/$rencanaId/usulan', {
      'destinasi_id': destinasiId,
      if (teks != null && teks.isNotEmpty) 'catatan': teks,
    });
    return UsulanDestinasi.dariJson(json as Map<String, dynamic>);
  }

  /// Menghapus usulan (hanya pengusul atau pembuat grup).
  Future<void> hapusUsulan(int rencanaId, int usulanId) =>
      ApiClient.hapus('/akun/rencana/$rencanaId/usulan/$usulanId');

  /// Memberi suara ([pilih] = true) atau membatalkannya ([pilih] = false).
  Future<UsulanDestinasi> ubahSuara(
    int rencanaId,
    int usulanId, {
    required bool pilih,
  }) async {
    final jalur = '/akun/rencana/$rencanaId/usulan/$usulanId/suara';
    final json = pilih ? await ApiClient.kirim(jalur) : await ApiClient.hapus(jalur);
    return UsulanDestinasi.dariJson(json as Map<String, dynamic>);
  }

  /// Menetapkan usulan sebagai destinasi FINAL & menutup voting
  /// (khusus pembuat). Hasil: daftar usulan terbaru, yang terpilih di atas.
  Future<List<UsulanDestinasi>> tetapkanDestinasi(int rencanaId, int usulanId) async =>
      _daftarUsulan(
        await ApiClient.kirim('/akun/rencana/$rencanaId/usulan/$usulanId/tetapkan'),
      );

  /// Membuka voting lagi (destinasi final dikosongkan, khusus pembuat).
  Future<List<UsulanDestinasi>> bukaVotingLagi(int rencanaId) async =>
      _daftarUsulan(await ApiClient.hapus('/akun/rencana/$rencanaId/tetapkan'));

  static List<UsulanDestinasi> _daftarUsulan(Object? json) => [
    for (final j in (json as List?) ?? const [])
      UsulanDestinasi.dariJson(j as Map<String, dynamic>),
  ];

  // ================================================== pengeluaran & biaya

  /// Daftar pengeluaran + hasil pembagian biaya.
  Future<RingkasanBiayaBersama> ambilBiaya(int rencanaId) async => RingkasanBiayaBersama.dariJson(
    await ApiClient.ambil('/akun/rencana/$rencanaId/pengeluaran'),
  );

  /// Mencatat pengeluaran baru ([pengeluaranId] kosong) atau mengubahnya.
  /// Server langsung mengirim ringkasan terbaru.
  Future<RingkasanBiayaBersama> simpanPengeluaran(
    int rencanaId, {
    int? pengeluaranId,
    required String judul,
    required String kategori,
    required int jumlah,
    required int pembayarId,
    DateTime? tanggal,
  }) async {
    final isi = {
      'judul': judul.trim(),
      'kategori': kategori,
      'jumlah': jumlah,
      'pembayar_id': pembayarId,
      'tanggal': _teksTanggal(tanggal),
    };
    final jalur = '/akun/rencana/$rencanaId/pengeluaran';
    final json = pengeluaranId == null
        ? await ApiClient.kirim(jalur, isi)
        : await ApiClient.ubah('$jalur/$pengeluaranId', isi);
    return RingkasanBiayaBersama.dariJson(json as Map<String, dynamic>);
  }

  /// Menghapus pengeluaran (hanya pembayar atau pembuat grup).
  Future<RingkasanBiayaBersama> hapusPengeluaran(int rencanaId, int pengeluaranId) async =>
      RingkasanBiayaBersama.dariJson(
        await ApiClient.hapus('/akun/rencana/$rencanaId/pengeluaran/$pengeluaranId'),
      );

  /// Menandai transfer [p] ("siapa bayar ke siapa") sudah lunas.
  /// Hanya pengirim atau penerimanya yang boleh.
  Future<RingkasanBiayaBersama> tandaiLunas(int rencanaId, Penyelesaian p) async =>
      RingkasanBiayaBersama.dariJson(
        await ApiClient.kirim('/akun/rencana/$rencanaId/pelunasan', {
          'dari_id': p.dariId,
          'ke_id': p.keId,
          'jumlah': p.jumlah,
        }) as Map<String, dynamic>,
      );

  /// Membatalkan tanda lunas (mis. salah tekan).
  Future<RingkasanBiayaBersama> batalkanLunas(int rencanaId, int pelunasanId) async =>
      RingkasanBiayaBersama.dariJson(
        await ApiClient.hapus('/akun/rencana/$rencanaId/pelunasan/$pelunasanId'),
      );

  static String? _teksTanggal(DateTime? t) => t == null
      ? null
      : '${t.year.toString().padLeft(4, '0')}-'
            '${t.month.toString().padLeft(2, '0')}-'
            '${t.day.toString().padLeft(2, '0')}';
}
