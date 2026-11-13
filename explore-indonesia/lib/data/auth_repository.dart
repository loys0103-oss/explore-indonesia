import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/pengguna.dart';
import 'akun_lokal.dart';
import 'data_contoh.dart';
import 'penyimpanan_lokal.dart';
import '../utils/bahasa.dart';

/// Kesalahan saat login/daftar, berisi pesan yang siap ditampilkan.
class AuthException implements Exception {
  const AuthException(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}

/// "Petugas resepsionis" yang mengurus akun: masuk, daftar, dan keluar.
///
/// SEKARANG: memeriksa akun secara lokal (akun contoh + akun yang
/// didaftarkan di perangkat ini, disimpan dengan hash kata sandi).
/// NANTI: method di bawah cukup diganti isinya dengan panggilan API Laravel.
/// Halaman Login/Daftar tidak perlu diubah karena hanya memanggil method ini.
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

  // TODO: ganti dengan API Laravel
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

  /// Petunjuk akun contoh untuk ditampilkan di halaman Login selama
  /// mode lokal. Hapus (kembalikan null) setelah API Laravel terhubung.
  // TODO: ganti dengan API Laravel
  String? get petunjukAkunContoh {
    if (DataContoh.akun.isEmpty) return null;
    final a = DataContoh.akun.first;
    return '${a.pengguna.email} / ${a.kataSandi}';
  }

  /// Dipanggil di Splash: kalau sebelumnya "Ingat saya", pulihkan sesinya.
  Pengguna? pulihkanSesi() {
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
    // TODO: ganti dengan API Laravel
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
    // TODO: ganti dengan API Laravel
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
    // TODO: ganti dengan API Laravel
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

  /// Gabungkan data akun dengan perubahan dari Edit Profil yang tersimpan.
  Pengguna _terapkanProfil(Pengguna dasar, {bool denganFoto = true}) {
    final ubahan = PenyimpananLokal.bacaJson(_kunciProfil(dasar.id));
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
    // TODO: ganti dengan API Laravel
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
    // TODO: ganti dengan API Laravel (unggah foto ke server)
    await PenyimpananLokal.simpanTeks(_kunciFoto(p.id), base64Encode(byte));
    _foto = byte;
    notifyListeners();
  }

  Future<void> hapusFoto() async {
    final p = _penggunaAktif;
    if (p == null) return;
    // TODO: ganti dengan API Laravel
    await PenyimpananLokal.hapus(_kunciFoto(p.id));
    _foto = null;
    notifyListeners();
  }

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
