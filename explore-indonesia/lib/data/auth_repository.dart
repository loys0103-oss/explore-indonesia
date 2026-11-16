import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/pengguna.dart';
import 'akun_lokal.dart';
import 'api_client.dart';
import 'data_contoh.dart';
import 'penyimpanan_lokal.dart';
import '../utils/bahasa.dart';

/// Kesalahan saat login/daftar, berisi pesan yang siap ditampilkan.
class AuthException implements Exception {
  const AuthException(this.pesan, {this.perluMasuk = false});
  final String pesan;

  /// true = gagal karena belum masuk; halaman sebaiknya membuka Login.
  final bool perluMasuk;

  @override
  String toString() => pesan;
}

/// "Petugas resepsionis" yang mengurus akun: masuk, daftar, dan keluar.
///
/// Ada dua cara kerja (dipilih lewat [pakaiApi]):
/// - API (dipakai aplikasi): akun disimpan di tabel `pengguna` Laravel.
///   Login menghasilkan TOKEN (Laravel Sanctum) yang dikirim di setiap
///   permintaan berikutnya. Kalau "Ingat saya" dicentang, token disimpan
///   di browser, sehingga pengguna tetap masuk setelah aplikasi dibuka ulang.
/// - Lokal (khusus tes otomatis, lihat test/flutter_test_config.dart):
///   akun contoh + akun yang didaftarkan di perangkat ini.
/// Halaman Login/Daftar/Edit Profil tidak perlu tahu bedanya, karena hanya
/// memanggil method di sini.
///
/// Memakai ChangeNotifier supaya header & Profil ikut berubah saat
/// nama/foto diubah.
///
/// Dibuat "singleton" (hanya ada satu petugas untuk seluruh aplikasi)
/// supaya semua halaman tahu siapa pengguna yang sedang masuk.
class AuthRepository extends ChangeNotifier {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  static const _jedaJaringan = Duration(milliseconds: 900);

  /// true = akun lewat API Laravel (aplikasi sungguhan).
  /// false = akun lokal (dipakai tes otomatis).
  static bool pakaiApi = true;

  /// Terisi kalau server menolak sesi yang sedang dipakai (token sudah
  /// tidak berlaku, misalnya karena akun diblokir admin). UtamaScreen
  /// membacanya untuk menampilkan pesan lalu kembali ke halaman Login.
  String? pesanSesiBerakhir;

  // Mode LOKAL (tes):
  // Akun yang didaftarkan di perangkat ini. Disimpan di browser (tetap ada
  // setelah refresh) TANPA kata sandi asli: hanya hash + garam
  // (lihat data/akun_lokal.dart untuk batasan keamanannya).
  static const _kunciAkun = 'akun_lokal_v1';
  final List<AkunLokal> _akunLokal = [];
  bool _akunDimuat = false;

  List<AkunLokal> get _daftarAkunLokal {
    if (!_akunDimuat) {
      _akunDimuat = true;
      final data = PenyimpananLokal.bacaJson(_kunciAkun);
      if (data is List) {
        for (final a in data) {
          try {
            _akunLokal.add(
              AkunLokal.fromJson(Map<String, dynamic>.from(a as Map)),
            );
          } catch (_) {
            // catatan rusak dilewati (tidak menghapus akun lain)
          }
        }
      }
    }
    return _akunLokal;
  }

  Future<void> _simpanAkunLokal() => PenyimpananLokal.simpanJson(
    _kunciAkun,
    _daftarAkunLokal.map((a) => a.toJson()).toList(),
  );

  /// Semua pengguna yang dikenal: akun contoh + akun lokal.
  Iterable<Pengguna> get _semuaPengguna => [
    for (final a in DataContoh.akun) a.pengguna,
    for (final a in _daftarAkunLokal) a.pengguna,
  ];

  /// Lupakan daftar akun di memori supaya dibaca ulang dari penyimpanan
  /// (meniru halaman di-refresh, khusus tes).
  @visibleForTesting
  void muatUlangAkun() {
    _akunLokal.clear();
    _akunDimuat = false;
  }

  Pengguna? _penggunaAktif;
  Uint8List? _foto;

  /// Ukuran maksimal foto profil yang disimpan (setelah dikecilkan).
  static const ukuranFotoMaks = 1500 * 1024; // 1,5 MB

  /// Foto profil pengguna yang sedang masuk (null = pakai inisial nama).
  Uint8List? get fotoProfil => _foto;

  /// Pengguna yang sedang masuk (null = belum masuk).
  Pengguna? get penggunaAktif => _penggunaAktif;
  bool get sudahMasuk => _penggunaAktif != null;

  /// Petunjuk akun contoh untuk ditampilkan di halaman Login.
  /// Pengguna contoh di Supabase (Sarah, Budi, ...) memakai kata sandi
  /// contoh yang sama (lihat migration tambah_password_ke_pengguna).
  /// Hapus (kembalikan null) sebelum aplikasi dipakai sungguhan.
  String? get petunjukAkunContoh {
    if (DataContoh.akun.isEmpty) return null;
    final a = DataContoh.akun.first;
    return '${a.pengguna.email} / ${a.kataSandi}';
  }

  /// Dipanggil di Splash: kalau sebelumnya "Ingat saya", pulihkan sesinya.
  Pengguna? pulihkanSesi() {
    if (pakaiApi) return _pulihkanSesiApi();
    final sesi = PenyimpananLokal.ambilSesi();
    _penggunaAktif = sesi == null ? null : _terapkanProfil(sesi);
    return _penggunaAktif;
  }

  /// Masuk dengan email ATAU nomor telepon + kata sandi.
  Future<Pengguna> masuk({
    required String identitas,
    required String kataSandi,
    required bool ingatSaya,
  }) async {
    if (pakaiApi) {
      return _masukApi(
        identitas: identitas,
        kataSandi: kataSandi,
        ingatSaya: ingatSaya,
      );
    }
    await Future.delayed(_jedaJaringan); // tiru waktu tunggu server

    final kunci = _rapikan(identitas);
    bool cocokIdentitas(Pengguna dasar) {
      // Nomor telepon yang sudah diubah di Edit Profil juga bisa dipakai.
      final p = _terapkanProfil(dasar, denganFoto: false);
      return _rapikan(p.email) == kunci || _rapikan(p.telepon) == kunci;
    }

    Pengguna? cocok;
    for (final a in DataContoh.akun) {
      if (cocokIdentitas(a.pengguna) && a.kataSandi == kataSandi) {
        cocok = a.pengguna;
      }
    }
    for (final a in _daftarAkunLokal) {
      if (cocok == null && cocokIdentitas(a.pengguna) && a.cocok(kataSandi)) {
        cocok = a.pengguna;
      }
    }

    // Pesan sengaja dibuat sama untuk "akun tidak ada" dan "sandi salah",
    // supaya orang lain tidak bisa menebak email mana yang terdaftar.
    if (cocok == null) {
      throw AuthException(
        tr(
          'Email/nomor telepon atau kata sandi salah. Silakan periksa kembali.',
          'Incorrect email/phone number or password. Please check again.',
        ),
      );
    }

    _penggunaAktif = _terapkanProfil(cocok);
    if (ingatSaya) {
      await PenyimpananLokal.simpanSesi(cocok);
    } else {
      await PenyimpananLokal.hapusSesi();
    }
    notifyListeners();
    return _penggunaAktif!;
  }

  /// Mendaftarkan akun baru. Setelah berhasil, pengguna diminta login.
  Future<void> daftar({
    required String nama,
    required String email,
    required String telepon,
    required String kataSandi,
  }) async {
    if (pakaiApi) {
      return _daftarApi(
        nama: nama,
        email: email,
        telepon: telepon,
        kataSandi: kataSandi,
      );
    }
    await Future.delayed(_jedaJaringan);

    final emailRapi = _rapikan(email);
    final teleponRapi = _rapikan(telepon);
    for (final dasar in _semuaPengguna) {
      final a = _terapkanProfil(dasar, denganFoto: false);
      if (_rapikan(a.email) == emailRapi) {
        throw AuthException(
          tr(
            'Email ini sudah terdaftar. Silakan masuk.',
            'This email is already registered. Please log in.',
          ),
        );
      }
      if (_rapikan(a.telepon) == teleponRapi) {
        throw AuthException(
          tr(
            'Nomor telepon ini sudah terdaftar.',
            'This phone number is already registered.',
          ),
        );
      }
    }

    // id lokal mulai 1000 dan selalu unik: lebih besar dari id akun mana
    // pun DAN dari id pengguna yang masih punya data tersimpan (pesanan,
    // notifikasi, favorit, profil). Jadi akun baru tidak pernah "mewarisi"
    // data milik akun lama.
    final idBaru =
        [
          999,
          for (final p in _semuaPengguna) p.id,
          ..._idPenggunaDiData(),
        ].reduce((a, b) => a > b ? a : b) +
        1;
    _daftarAkunLokal.add(
      AkunLokal.buat(
        Pengguna(
          id: idBaru,
          nama: nama.trim(),
          email: email.trim(),
          telepon: telepon.trim(),
        ),
        kataSandi,
      ),
    );
    await _simpanAkunLokal();
  }

  /// Keluar akun: lupakan pengguna dan hapus sesi tersimpan.
  Future<void> keluar() async {
    pesanSesiBerakhir = null;
    if (pakaiApi && ApiClient.token != null) {
      // Minta server menghapus token ini. Kalau server sedang mati,
      // pengguna tetap dikeluarkan dari aplikasi.
      try {
        await ApiClient.kirim('/akun/keluar');
      } on ApiException catch (_) {
        // diabaikan
      }
    }
    ApiClient.token = null;
    // Hanya SESI yang dihapus. Riwayat pesanan, favorit, notifikasi, dan
    // profil tetap tersimpan (dikelompokkan per akun), jadi tidak hilang
    // dan tidak tercampur dengan akun lain.
    _penggunaAktif = null;
    _foto = null;
    await PenyimpananLokal.hapusSesi();
    notifyListeners();
  }

  // ------------------------------------------------------------ profil
  static String _kunciProfil(int id) => 'profil_$id';
  static String _kunciFoto(int id) => 'foto_profil_$id';

  /// Gabungkan data akun dengan perubahan dari Edit Profil yang tersimpan,
  /// lalu muat foto profil. Di mode API, nama & telepon selalu dari server
  /// (perubahan lokal lama diabaikan); yang diambil dari browser hanya foto.
  Pengguna _terapkanProfil(Pengguna dasar, {bool denganFoto = true}) {
    final ubahan = pakaiApi
        ? null
        : PenyimpananLokal.bacaJson(_kunciProfil(dasar.id));
    var hasil = dasar;
    if (ubahan is Map) {
      hasil = dasar.copyWith(
        nama: ubahan['nama'] as String?,
        telepon: ubahan['telepon'] as String?,
      );
    }
    if (denganFoto) {
      final teksFoto = PenyimpananLokal.bacaTeks(_kunciFoto(dasar.id));
      try {
        _foto = teksFoto == null ? null : base64Decode(teksFoto);
      } catch (_) {
        _foto = null; // catatan foto rusak -> pakai inisial
      }
    }
    return hasil;
  }

  /// Simpan perubahan nama & nomor telepon.
  /// Email TIDAK bisa diubah di sini karena butuh verifikasi dari server.
  Future<Pengguna> perbaruiProfil({
    required String nama,
    required String telepon,
  }) async {
    if (pakaiApi) return _perbaruiProfilApi(nama: nama, telepon: telepon);
    await Future.delayed(_jedaJaringan);
    final p = _penggunaAktif;
    if (p == null) {
      throw AuthException(tr('Masuk ke akunmu dulu.', 'Please log in first.'));
    }
    final teleponRapi = _rapikan(telepon);
    for (final dasar in _semuaPengguna) {
      if (dasar.id == p.id) continue;
      final lain = _terapkanProfil(dasar, denganFoto: false);
      if (_rapikan(lain.telepon) == teleponRapi) {
        throw AuthException(
          tr(
            'Nomor telepon ini sudah dipakai akun lain.',
            'This phone number is used by another account.',
          ),
        );
      }
    }
    final baru = p.copyWith(nama: nama.trim(), telepon: telepon.trim());
    await PenyimpananLokal.simpanJson(_kunciProfil(p.id), {
      'nama': baru.nama,
      'telepon': baru.telepon,
    });
    _penggunaAktif = baru;
    notifyListeners();
    return baru;
  }

  /// Simpan foto profil (byte gambar) supaya tetap ada setelah refresh.
  Future<void> simpanFoto(Uint8List byte) async {
    final p = _penggunaAktif;
    if (p == null) {
      throw AuthException(tr('Masuk ke akunmu dulu.', 'Please log in first.'));
    }
    if (byte.isEmpty) {
      throw AuthException(tr('File foto kosong.', 'The photo file is empty.'));
    }
    if (byte.length > ukuranFotoMaks) {
      throw AuthException(
        tr(
          'Ukuran foto terlalu besar. Pilih foto di bawah 1,5 MB.',
          'Photo is too large. Choose a photo under 1.5 MB.',
        ),
      );
    }
    // Foto masih disimpan di browser: tabel pengguna belum punya kolom foto.
    await PenyimpananLokal.simpanTeks(_kunciFoto(p.id), base64Encode(byte));
    _foto = byte;
    notifyListeners();
  }

  Future<void> hapusFoto() async {
    final p = _penggunaAktif;
    if (p == null) return;
    await PenyimpananLokal.hapus(_kunciFoto(p.id));
    _foto = null;
    notifyListeners();
  }

  // ======================================================== mode API
  // Alamat API (lihat backend-eksplore/routes/api.php):
  //   POST /akun/daftar   POST /akun/masuk   POST /akun/keluar
  //   GET  /akun/profil   PUT  /akun/profil

  Pengguna? _pulihkanSesiApi() {
    final token = PenyimpananLokal.ambilToken();
    final sesi = PenyimpananLokal.ambilSesi();
    if (token == null || sesi == null) {
      // Belum pernah "Ingat saya", atau sesi lama dari mode lokal
      // (tanpa token): harus login ke server.
      _penggunaAktif = null;
      ApiClient.token = null;
      return null;
    }
    ApiClient.token = token;
    _penggunaAktif = _terapkanProfil(sesi);
    // Data tersimpan langsung dipakai supaya aplikasi cepat terbuka.
    // Sambil jalan, tanyakan server apakah token masih berlaku dan
    // ambil data profil terbaru (mungkin diubah admin).
    unawaited(segarkanProfil());
    return _penggunaAktif;
  }

  /// Ambil profil terbaru dari server (GET /akun/profil).
  /// Kalau token ditolak (401/403), sesi diakhiri dan [pesanSesiBerakhir]
  /// terisi. Kalau server sedang mati, data tersimpan tetap dipakai.
  Future<void> segarkanProfil() async {
    final token = ApiClient.token;
    if (!pakaiApi || token == null) return;
    try {
      final json = await ApiClient.ambil('/akun/profil');
      if (ApiClient.token != token) return; // sudah keluar / ganti akun
      final p = _penggunaDariJson(json);
      _penggunaAktif = _terapkanProfil(p);
      if (PenyimpananLokal.ambilToken() == token) {
        await PenyimpananLokal.simpanSesi(p);
      }
      notifyListeners();
    } on ApiException catch (e) {
      if (ApiClient.token != token) return;
      if (e.sesiDitolak) await akhiriSesi(e.pesan);
    } on AuthException catch (_) {
      // jawaban server aneh: tetap pakai data tersimpan
    }
  }

  /// Server menolak token: keluarkan pengguna dari aplikasi.
  Future<void> akhiriSesi(String pesan) async {
    pesanSesiBerakhir = pesan;
    ApiClient.token = null;
    _penggunaAktif = null;
    _foto = null;
    await PenyimpananLokal.hapusSesi();
    notifyListeners();
  }

  Pengguna _penggunaDariJson(dynamic json) {
    if (json is! Map) {
      throw AuthException(
        tr(
          'Jawaban server tidak bisa dibaca.',
          'The server response could not be read.',
        ),
      );
    }
    return Pengguna.fromJson(Map<String, dynamic>.from(json));
  }

  Future<Pengguna> _masukApi({
    required String identitas,
    required String kataSandi,
    required bool ingatSaya,
  }) async {
    final dynamic json;
    try {
      json = await ApiClient.kirim('/akun/masuk', {
        'identitas': identitas.trim(),
        'password': kataSandi,
      });
    } on ApiException catch (e) {
      throw AuthException(e.pesan);
    }
    final token = json is Map ? json['token'] : null;
    if (token is! String || token.isEmpty) {
      throw AuthException(
        tr(
          'Jawaban server tidak bisa dibaca.',
          'The server response could not be read.',
        ),
      );
    }
    final p = _penggunaDariJson((json as Map)['pengguna']);

    ApiClient.token = token;
    pesanSesiBerakhir = null;
    _penggunaAktif = _terapkanProfil(p);
    if (ingatSaya) {
      await PenyimpananLokal.simpanToken(token);
      await PenyimpananLokal.simpanSesi(p);
    } else {
      // Token hanya diingat selama aplikasi terbuka.
      await PenyimpananLokal.hapusSesi();
    }
    notifyListeners();
    return _penggunaAktif!;
  }

  Future<void> _daftarApi({
    required String nama,
    required String email,
    required String telepon,
    required String kataSandi,
  }) async {
    try {
      await ApiClient.kirim('/akun/daftar', {
        'nama': nama.trim(),
        'email': email.trim(),
        'hp': telepon.trim(),
        'password': kataSandi,
      });
    } on ApiException catch (e) {
      throw AuthException(e.pesan);
    }
  }

  Future<Pengguna> _perbaruiProfilApi({
    required String nama,
    required String telepon,
  }) async {
    if (_penggunaAktif == null || ApiClient.token == null) {
      throw AuthException(tr('Masuk ke akunmu dulu.', 'Please log in first.'));
    }
    final dynamic json;
    try {
      json = await ApiClient.ubah('/akun/profil', {
        'nama': nama.trim(),
        'hp': telepon.trim(),
      });
    } on ApiException catch (e) {
      if (e.sesiDitolak) await akhiriSesi(e.pesan);
      throw AuthException(e.pesan);
    }
    final p = _penggunaDariJson(json);
    _penggunaAktif = _terapkanProfil(p);
    if (PenyimpananLokal.ambilToken() != null) {
      await PenyimpananLokal.simpanSesi(p);
    }
    notifyListeners();
    return _penggunaAktif!;
  }

  // ====================================================== mode lokal

  /// Semua id pengguna yang muncul di data tersimpan (tanpa mengubah data).
  Iterable<int> _idPenggunaDiData() sync* {
    // Catatan per akun: profil_<id>, foto_profil_<id>, favorit_<id>.
    final pola = RegExp(
      r'^(?:flutter\.)?(?:profil|foto_profil|favorit)_(\d+)$',
    );
    for (final k in PenyimpananLokal.semuaKunci) {
      final m = pola.firstMatch(k);
      if (m != null) yield int.parse(m.group(1)!);
    }
    // Pesanan & notifikasi menyimpan user_id di dalam datanya.
    final pesanan = PenyimpananLokal.bacaJson('data_pemesanan_v1');
    if (pesanan is Map && pesanan['pemesanan'] is List) {
      for (final p in pesanan['pemesanan'] as List) {
        final id = (p as Map)['user_id'];
        if (id is num) yield id.toInt();
      }
    }
    final notif = PenyimpananLokal.bacaJson('notifikasi_v1');
    if (notif is List) {
      for (final n in notif) {
        final id = (n as Map)['user_id'];
        if (id is num) yield id.toInt();
      }
    }
  }

  /// Huruf kecil + tanpa spasi + tanpa tanda hubung, supaya
  /// "0812-3456 7890" dan "081234567890" dianggap sama.
  String _rapikan(String teks) =>
      teks.trim().toLowerCase().replaceAll(RegExp(r'[\s-]'), '');
}
