import 'package:flutter/foundation.dart';

import '../models/rencana_perjalanan.dart';
import 'auth_repository.dart';
import 'penyimpanan_lokal.dart';
import 'saran_jadwal.dart';

/// "Petugas" yang mengurus Rencana Perjalanan & Anggaran.
///
/// VERSI AWAL: rencana disusun manual oleh pengguna dan disimpan di
/// perangkat (browser/HP) lewat [PenyimpananLokal], terpisah untuk setiap
/// akun. Belum ada tabel di Laravel/Supabase. Kalau nanti dipindah ke
/// server, cukup isi method di class ini dengan panggilan API; halaman-
/// halamannya tidak perlu diubah (sama seperti FavoritRepository).
///
/// Memakai ChangeNotifier, jadi halaman yang mendengarkan otomatis
/// berubah saat rencana ditambah, diubah, atau dihapus.
class RencanaRepository extends ChangeNotifier {
  RencanaRepository._() {
    // Ganti akun / keluar -> muat rencana milik akun yang baru.
    AuthRepository.instance.addListener(_akunBerubah);
  }
  static final RencanaRepository instance = RencanaRepository._();

  /// Pemilik data yang sedang dimuat ('tamu' kalau belum masuk).
  String? _pemilik;
  List<RencanaPerjalanan> _daftar = [];

  /// Dipakai supaya id baru tidak pernah kembar, walaupun dibuat
  /// berkali-kali dalam milidetik yang sama.
  int _idTerakhir = 0;

  String get _pemilikSekarang {
    final id = AuthRepository.instance.penggunaAktif?.id;
    return id == null ? 'tamu' : '$id';
  }

  String get _kunci => 'rencana_perjalanan_v1_$_pemilikSekarang';

  void _akunBerubah() {
    if (_pemilik == _pemilikSekarang) return;
    _muat();
    notifyListeners();
  }

  void _pastikanTermuat() {
    if (_pemilik != _pemilikSekarang) _muat();
  }

  void _muat() {
    _pemilik = _pemilikSekarang;
    final json = PenyimpananLokal.bacaJson(_kunci);
    _daftar = [
      if (json is List)
        for (final r in json)
          if (r is Map<String, dynamic>) RencanaPerjalanan.fromJson(r),
    ];
  }

  Future<void> _simpan() async {
    notifyListeners();
    await PenyimpananLokal.simpanJson(_kunci, [
      for (final r in _daftar) r.toJson(),
    ]);
  }

  int _idBaru() {
    final sekarang = DateTime.now().millisecondsSinceEpoch;
    _idTerakhir = sekarang > _idTerakhir ? sekarang : _idTerakhir + 1;
    return _idTerakhir;
  }

  /// Hanya untuk tes: lupakan data di memori supaya dimuat ulang.
  @visibleForTesting
  void muatUlang() {
    _pemilik = null;
    _daftar = [];
  }

  // ================================================================ baca

  /// Semua rencana, yang tanggal mulainya paling dekat di atas.
  List<RencanaPerjalanan> get semua {
    _pastikanTermuat();
    return List.unmodifiable(
      [..._daftar]..sort((a, b) => a.tanggalMulai.compareTo(b.tanggalMulai)),
    );
  }

  RencanaPerjalanan? ambil(int id) {
    _pastikanTermuat();
    for (final r in _daftar) {
      if (r.id == id) return r;
    }
    return null;
  }

  // ============================================================ rencana

  Future<RencanaPerjalanan> buat({
    required String judul,
    required DateTime tanggalMulai,
    required int jumlahHari,
    int jumlahOrang = 1,
    int anggaranPerOrang = 0,
  }) async {
    _pastikanTermuat();
    final r = RencanaPerjalanan(
      id: _idBaru(),
      judul: judul.trim(),
      tanggalMulai: DateTime(
        tanggalMulai.year,
        tanggalMulai.month,
        tanggalMulai.day,
      ),
      jumlahHari: jumlahHari.clamp(1, RencanaPerjalanan.maksHari),
      jumlahOrang: jumlahOrang.clamp(1, RencanaPerjalanan.maksOrang),
      anggaranPerOrang: anggaranPerOrang < 0 ? 0 : anggaranPerOrang,
      dibuatPada: DateTime.now(),
    );
    _daftar.add(r);
    await _simpan();
    return r;
  }

  /// Ganti satu rencana dengan versi barunya (id sama).
  Future<void> perbarui(RencanaPerjalanan baru) async {
    _pastikanTermuat();
    final i = _daftar.indexWhere((r) => r.id == baru.id);
    if (i < 0) return;
    _daftar[i] = baru;
    await _simpan();
  }

  Future<void> hapus(int id) async {
    _pastikanTermuat();
    _daftar.removeWhere((r) => r.id == id);
    await _simpan();
  }

  // ========================================================== kunjungan

  /// Tombol "Tambah ke Rencana" di halaman destinasi.
  /// Kunjungan baru ditaruh paling akhir di hari yang dipilih.
  Future<void> tambahKunjungan({
    required int rencanaId,
    required int hari,
    required int wisataId,
    required String namaWisata,
    required String lokasi,
    required String fotoUtama,
    required int hargaTiket,
  }) async {
    final r = ambil(rencanaId);
    if (r == null) return;
    final k = KunjunganRencana(
      id: _idBaru(),
      wisataId: wisataId,
      namaWisata: namaWisata,
      lokasi: lokasi,
      fotoUtama: fotoUtama,
      hargaTiket: hargaTiket < 0 ? 0 : hargaTiket,
      hari: hari.clamp(1, r.jumlahHari),
    );
    await perbarui(r.salinDengan(kunjungan: [...r.kunjungan, k]));
  }

  /// Ubah hari, biaya, atau catatan satu kunjungan.
  /// Kalau harinya berubah, kunjungan pindah ke urutan terakhir hari baru.
  Future<void> ubahKunjungan(int rencanaId, KunjunganRencana baru) async {
    final r = ambil(rencanaId);
    if (r == null) return;
    final lama = r.kunjungan.where((k) => k.id == baru.id).firstOrNull;
    if (lama == null) return;
    final daftar = [...r.kunjungan];
    if (lama.hari == baru.hari) {
      daftar[daftar.indexOf(lama)] = baru;
    } else {
      daftar
        ..remove(lama)
        ..add(baru);
    }
    await perbarui(r.salinDengan(kunjungan: daftar));
  }

  Future<void> hapusKunjungan(int rencanaId, int kunjunganId) async {
    final r = ambil(rencanaId);
    if (r == null) return;
    await perbarui(
      r.salinDengan(
        kunjungan: [
          for (final k in r.kunjungan)
            if (k.id != kunjunganId) k,
        ],
      ),
    );
  }

  /// Geser kunjungan satu langkah ke atas (naik = true) atau ke bawah,
  /// hanya di dalam hari yang sama.
  Future<void> geserKunjungan(
    int rencanaId,
    int kunjunganId, {
    required bool naik,
  }) async {
    final r = ambil(rencanaId);
    if (r == null) return;
    final k = r.kunjungan.where((k) => k.id == kunjunganId).firstOrNull;
    if (k == null) return;
    final sehari = r.kunjunganHari(k.hari);
    final posisi = sehari.indexOf(k);
    final tujuan = naik ? posisi - 1 : posisi + 1;
    if (tujuan < 0 || tujuan >= sehari.length) return;

    // Tukar tempat dengan tetangganya di daftar lengkap.
    final daftar = [...r.kunjungan];
    final i = daftar.indexOf(k);
    final j = daftar.indexOf(sehari[tujuan]);
    daftar[i] = sehari[tujuan];
    daftar[j] = k;
    await perbarui(r.salinDengan(kunjungan: daftar));
  }

  /// Tombol "Saran Jadwal Otomatis": bagi ulang semua kunjungan ke
  /// hari-hari perjalanan memakai [SaranJadwal]. Biaya & catatan tetap.
  Future<void> terapkanSaranJadwal(int rencanaId) async {
    final r = ambil(rencanaId);
    if (r == null || r.kunjungan.isEmpty) return;
    await perbarui(r.salinDengan(kunjungan: SaranJadwal.susun(r)));
  }
}
