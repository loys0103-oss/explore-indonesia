import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/detail_pemesanan.dart';
import '../models/draf_pemesanan.dart';
import '../models/e_tiket.dart';
import '../models/metode_pembayaran.dart';
import '../models/notifikasi.dart';
import '../models/pembayaran.dart';
import '../models/pengajuan_refund.dart';
import '../models/pemesanan.dart';
import '../models/status.dart';
import 'auth_repository.dart';
import 'data_contoh_detail.dart';
import 'notifikasi_repository.dart';
import 'penyimpanan_lokal.dart';
import 'pesanan_server_repository.dart';
import 'sumber_metode_pembayaran.dart';
import '../utils/bahasa.dart';

/// Kesalahan saat membuat pesanan/pembayaran, berisi pesan siap tampil.
class PemesananException implements Exception {
  const PemesananException(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}

/// Aturan pembatalan LOKAL yang bisa diubah di satu tempat.
///
/// TODO: ganti dengan API Laravel (aturan & keputusan pembatalan dari server).
class AturanPembatalan {
  AturanPembatalan._();

  /// Pesanan LUNAS boleh dibatalkan paling lambat H-[batasHariSebelumKunjungan].
  /// 1 = paling lambat sehari sebelum tanggal kunjungan.
  static const batasHariSebelumKunjungan = 1;

  /// Boleh membatalkan pesanan yang sudah lunas?
  static const bolehBatalSetelahLunas = true;

  /// Pilihan alasan di lembar pembatalan.
  static const pilihanAlasan = [
    'Rencana perjalanan berubah',
    'Salah memilih tanggal atau jumlah tiket',
    'Ingin mengganti metode pembayaran',
    'Menemukan harga atau destinasi lain',
    'Alasan lainnya',
  ];
}

/// "Kasir" aplikasi: membuat pesanan, mencatat pembayaran, menerbitkan e-tiket.
///
/// ============================  MODE SIMULASI  ============================
/// Belum ada server Laravel dan payment gateway. Semua pembayaran di sini
/// hanya SIMULASI. Tidak ada uang yang berpindah. Status "Lunas" hanya
/// muncul setelah pembayaran berstatus [StatusPembayaran.berhasil].
///
/// Data disimpan di penyimpanan lokal browser (tetap ada setelah refresh),
/// sebagai pengganti database server untuk sementara.
/// ========================================================================
///
/// Memakai ChangeNotifier supaya halaman (misal tab Pesanan) ikut berubah
/// saat status pesanan berubah.
class PemesananRepository extends ChangeNotifier {
  PemesananRepository._();
  static final PemesananRepository instance = PemesananRepository._();

  static const _jedaJaringan = Duration(milliseconds: 600);
  static const _kunciSimpan = 'data_pemesanan_v1';

  /// Biaya layanan per pesanan. 0 = gratis.
  /// TODO: ganti dengan API Laravel (biaya ditentukan server).
  static const biayaLayanan = 0;

  /// Batas waktu bayar untuk metode online.
  static const batasWaktuOnline = Duration(minutes: 60);

  /// true = mode simulasi aktif (dipakai untuk label di layar).
  static const modeSimulasi = true;

  // TODO: ganti dengan API Laravel
  final List<Pemesanan> _pemesanan = [];
  final List<Pembayaran> _pembayaran = [];
  final List<ETiket> _eTiket = [];
  final List<PengajuanRefund> _refund = [];
  int _nomorUrut = 0;
  bool _dimuat = false;

  /// Bisa diganti di tes supaya jam "sekarang" dapat diatur.
  @visibleForTesting
  DateTime Function() sekarang = DateTime.now;

  final _notif = NotifikasiRepository.instance;

  // ------------------------------------------------------------ simpan/muat
  /// Baca data dari penyimpanan lokal (sekali saja).
  void _muat() {
    if (_dimuat) return;
    _dimuat = true;
    final data = PenyimpananLokal.bacaJson(_kunciSimpan);
    if (data is! Map) return;
    List<Map<String, dynamic>> daftar(String kunci) => [
      for (final x in (data[kunci] as List? ?? const []))
        Map<String, dynamic>.from(x as Map),
    ];
    try {
      _pemesanan.addAll(daftar('pemesanan').map(Pemesanan.fromJson));
      _pembayaran.addAll(daftar('pembayaran').map(Pembayaran.fromJson));
      _eTiket.addAll(daftar('e_tiket').map(ETiket.fromJson));
      _refund.addAll(daftar('refund').map(PengajuanRefund.fromJson));
      _nomorUrut = (data['nomor_urut'] as num?)?.toInt() ?? _pemesanan.length;
    } catch (_) {
      // Catatan rusak: mulai dari kosong daripada aplikasi berhenti.
      _pemesanan.clear();
      _pembayaran.clear();
      _eTiket.clear();
      _refund.clear();
      _nomorUrut = 0;
    }
  }

  void _simpan() => unawaited(
    PenyimpananLokal.simpanJson(_kunciSimpan, {
      'nomor_urut': _nomorUrut,
      'pemesanan': _pemesanan.map((p) => p.keJsonLokal()).toList(),
      'pembayaran': _pembayaran.map((b) => b.keJsonLokal()).toList(),
      'e_tiket': _eTiket.map((e) => e.keJsonLokal()).toList(),
      'refund': _refund.map((r) => r.toJson()).toList(),
    }),
  );

  /// Simpan + umumkan ke semua halaman yang mendengarkan.
  void _berubah() {
    _simpan();
    notifyListeners();
  }

  // ------------------------------------------------------------ metode
  /// Sumber daftar metode pembayaran:
  /// aplikasi = API Laravel (tabel pembayaran, hanya yang aktif),
  /// tes = data contoh (lihat test/flutter_test_config.dart).
  static SumberMetodePembayaran sumberMetode = SumberMetodeApi();

  // Daftar terakhir yang berhasil diambil, untuk metodeDariKode().
  List<MetodePembayaran> _metodeTerakhir = const [];

  /// Metode pembayaran yang boleh dipilih (selalu diambil baru dari server,
  /// supaya saklar di admin langsung berpengaruh).
  Future<List<MetodePembayaran>> ambilMetodePembayaran() async {
    final daftar = await sumberMetode.ambilSemua();
    _metodeTerakhir = daftar;
    return List.of(daftar);
  }

  /// Mencari metode dari kode yang tersimpan di pembayaran.
  /// Urutan: daftar terakhir dari server, lalu data contoh (supaya pesanan
  /// lama yang memakai metode yang sekarang tidak ada lagi, mis.
  /// "Bayar di Lokasi", tetap bisa ditampilkan).
  MetodePembayaran? metodeDariKode(String kode) {
    for (final m in [..._metodeTerakhir, ...DataContohDetail.metodePembayaran]) {
      if (m.kode == kode) return m;
    }
    return null;
  }

  // ------------------------------------------------------------ pesanan
  /// Membuat pesanan baru berstatus "Menunggu Pembayaran".
  ///
  /// Harga dihitung ULANG di sini dari data tiket (bukan dari angka di
  /// layar), meniru server yang tidak boleh percaya total dari aplikasi.
  Future<Pemesanan> buatPemesanan(DrafPemesanan draf) async {
    // PENGAMAN (Langkah 7): di aplikasi sungguhan pesanan WAJIB dibuat di
    // server (PesananServerRepository). Alur lokal ini hanya untuk tes lama.
    // Tanpa pengaman ini, aplikasi yang masih menjalankan kode lama bisa
    // menampilkan "Menunggu Pembayaran" padahal pesanan tidak sampai ke
    // server (hanya tersimpan di browser).
    if (PesananServerRepository.pakaiApi) {
      throw PemesananException(
        tr(
          'Pesanan tidak bisa dibuat: aplikasi memakai alur lama. Muat ulang aplikasi (hot restart), lalu pesan lagi.',
          'The booking could not be placed: the app is using the old flow. Restart the app, then book again.',
        ),
      );
    }
    await Future.delayed(_jedaJaringan);
    _muat();
    final pengguna = AuthRepository.instance.penggunaAktif;
    if (pengguna == null) {
      throw PemesananException(
        tr(
          'Masuk ke akunmu dulu untuk memesan.',
          'Please log in first to book.',
        ),
      );
    }
    final hariIni = _tanggalSaja(sekarang());
    if (_tanggalSaja(draf.tanggalKunjungan).isBefore(hariIni)) {
      throw PemesananException(
        tr(
          'Tanggal kunjungan tidak boleh di masa lalu.',
          'The visit date cannot be in the past.',
        ),
      );
    }
    final detail = <DetailPemesanan>[];
    for (final (tiketDraf, jumlah) in draf.tiketDipilih) {
      final tiket = DataContohDetail.tiket.firstWhere(
        (t) => t.id == tiketDraf.id && t.wisataId == draf.wisata.id,
        orElse: () => throw PemesananException(
          tr('Jenis tiket tidak valid.', 'Invalid ticket type.'),
        ),
      );
      if (jumlah > tiket.maksPerPesanan) {
        throw PemesananException(
          tr(
            'Tiket ${tiket.jenis} maksimal ${tiket.maksPerPesanan} per pesanan.',
            'Max ${tiket.maksPerPesanan} ${trNama(tiket.jenis)} tickets per booking.',
          ),
        );
      }
      detail.add(
        DetailPemesanan(
          id: detail.length + 1,
          pemesananId: 0, // diisi di bawah
          tiketId: tiket.id,
          jenisTiket: tiket.jenis,
          jumlah: jumlah,
          hargaSatuan: tiket.harga,
        ),
      );
    }
    if (detail.isEmpty) {
      throw PemesananException(
        tr('Pilih minimal 1 tiket.', 'Choose at least 1 ticket.'),
      );
    }

    final id = ++_nomorUrut;
    final subtotal = detail.fold(0, (s, d) => s + d.subtotal);
    final pesanan = Pemesanan(
      id: id,
      kodeBooking: 'EXP-${sekarang().year}-${id.toString().padLeft(5, '0')}',
      userId: pengguna.id,
      wisataId: draf.wisata.id,
      namaWisata: draf.wisata.nama,
      fotoWisata: draf.wisata.fotoUtama,
      tanggalKunjungan: _tanggalSaja(draf.tanggalKunjungan),
      namaPemesan: draf.namaPemesan.trim(),
      emailPemesan: draf.emailPemesan.trim(),
      teleponPemesan: draf.teleponPemesan.trim(),
      totalHarga: subtotal + biayaLayanan,
      biayaLayanan: biayaLayanan,
      status: StatusPemesanan.menungguPembayaran,
      dibuatPada: sekarang(),
      detail: [
        for (final d in detail)
          DetailPemesanan(
            id: d.id,
            pemesananId: id,
            tiketId: d.tiketId,
            jenisTiket: d.jenisTiket,
            jumlah: d.jumlah,
            hargaSatuan: d.hargaSatuan,
          ),
      ],
    );
    _pemesanan.add(pesanan);
    _notif.tambah(
      userId: pengguna.id,
      kategori: KategoriNotifikasi.konfirmasiPemesanan,
      kode: 'pesanan_dibuat',
      data: {
        'kode': pesanan.kodeBooking,
        'wisata': pesanan.namaWisata,
        'tanggal': pesanan.tanggalKunjungan.toIso8601String(),
        'jumlah': '${pesanan.jumlahTiket}',
      },
      pemesananId: id,
    );
    _berubah();
    return pesanan;
  }

  Pemesanan? ambilPemesanan(int id) {
    _muat();
    _perbaruiStatusOtomatis();
    for (final p in _pemesanan) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Semua pesanan milik pengguna yang sedang masuk, terbaru di atas.
  List<Pemesanan> pesananSaya() {
    _muat();
    _perbaruiStatusOtomatis();
    final userId = AuthRepository.instance.penggunaAktif?.id;
    return _pemesanan
        .where((p) => p.userId == userId)
        .toList()
        .reversed
        .toList();
  }

  /// Tab Aktif: menunggu pembayaran & sudah lunas (belum dikunjungi).
  List<Pemesanan> pesananAktif() =>
      pesananSaya().where((p) => p.status.masihAktif).toList();

  /// Tab Riwayat: selesai, dibatalkan, gagal.
  List<Pemesanan> pesananRiwayat() =>
      pesananSaya().where((p) => !p.status.masihAktif).toList();

  /// Pesanan LUNAS dengan tanggal kunjungan paling dekat (untuk banner).
  Pemesanan? perjalananTerdekat() {
    final lunas =
        pesananSaya().where((p) => p.status == StatusPemesanan.aktif).toList()
          ..sort((a, b) => a.tanggalKunjungan.compareTo(b.tanggalKunjungan));
    return lunas.isEmpty ? null : lunas.first;
  }

  /// Perubahan status yang terjadi karena waktu berjalan:
  /// - lunas & tanggal kunjungan sudah lewat      -> Selesai
  /// - belum dibayar & tanggal kunjungan lewat    -> Gagal
  /// - lunas & kunjungan hari ini/besok           -> notifikasi pengingat
  /// TODO: ganti dengan API Laravel (server yang memutuskan status).
  void _perbaruiStatusOtomatis() {
    final hariIni = _tanggalSaja(sekarang());
    var berubah = false;
    for (var i = 0; i < _pemesanan.length; i++) {
      final p = _pemesanan[i];
      final lewat = p.tanggalKunjungan.isBefore(hariIni);
      if (p.status == StatusPemesanan.aktif && lewat) {
        _pemesanan[i] = p.copyWith(status: StatusPemesanan.selesai);
        berubah = true;
      } else if (p.status == StatusPemesanan.menungguPembayaran && lewat) {
        _pemesanan[i] = p.copyWith(status: StatusPemesanan.gagal);
        _tutupPembayaranMenunggu(p.id, StatusPembayaran.kedaluwarsa);
        berubah = true;
      } else if (p.status == StatusPemesanan.aktif &&
          p.tanggalKunjungan.difference(hariIni).inDays <= 1) {
        final besok = p.tanggalKunjungan.isAfter(hariIni);
        _notif.tambah(
          userId: p.userId,
          kategori: KategoriNotifikasi.pengingatKunjungan,
          kode: besok ? 'pengingat_besok' : 'pengingat_hari_ini',
          data: {'kode': p.kodeBooking, 'wisata': p.namaWisata},
          pemesananId: p.id,
          kunci: 'pengingat_${p.id}',
        );
      }
    }
    if (berubah) {
      _simpan();
      // Diumumkan sesudah layar selesai digambar (fungsi ini bisa
      // terpanggil saat halaman sedang dibuat).
      scheduleMicrotask(notifyListeners);
    }
  }

  // ------------------------------------------------------------ pembatalan
  /// null = boleh dibatalkan. Selain itu berisi alasan tidak bisa dibatalkan.
  String? alasanTidakBisaBatal(Pemesanan p) {
    switch (p.status) {
      case StatusPemesanan.selesai:
        return tr(
          'Pesanan yang sudah selesai tidak dapat dibatalkan.',
          'Completed bookings cannot be cancelled.',
        );
      case StatusPemesanan.dibatalkan:
        return tr(
          'Pesanan ini sudah dibatalkan.',
          'This booking is already cancelled.',
        );
      case StatusPemesanan.gagal:
        return tr(
          'Pesanan ini sudah tidak berlaku.',
          'This booking is no longer valid.',
        );
      case StatusPemesanan.menungguPembayaran:
        return null; // belum dibayar: boleh kapan saja
      case StatusPemesanan.aktif:
        if (!AturanPembatalan.bolehBatalSetelahLunas) {
          return tr(
            'Pesanan yang sudah lunas tidak dapat dibatalkan.',
            'Paid bookings cannot be cancelled.',
          );
        }
        final batas = p.tanggalKunjungan.subtract(
          const Duration(days: AturanPembatalan.batasHariSebelumKunjungan),
        );
        if (_tanggalSaja(sekarang()).isAfter(batas)) {
          return tr(
            'Batas pembatalan sudah lewat (paling lambat H-${AturanPembatalan.batasHariSebelumKunjungan} sebelum tanggal kunjungan).',
            'The cancellation deadline has passed (at the latest ${AturanPembatalan.batasHariSebelumKunjungan} day(s) before the visit date).',
          );
        }
        return null;
    }
  }

  bool bisaDibatalkan(Pemesanan p) => alasanTidakBisaBatal(p) == null;

  /// Membatalkan pesanan. Riwayat TIDAK dihapus: status menjadi
  /// "Dibatalkan" dan waktu + alasan pembatalan dicatat.
  ///
  /// Pengembalian dana (refund) BELUM otomatis; untuk pesanan lunas,
  /// pengguna diarahkan ke Pusat Bantuan.
  Future<Pemesanan> batalkan(int pemesananId, {required String alasan}) async {
    // TODO: ganti dengan API Laravel
    await Future.delayed(_jedaJaringan);
    final p = ambilPemesanan(pemesananId);
    final userId = AuthRepository.instance.penggunaAktif?.id;
    if (p == null || p.userId != userId) {
      throw PemesananException(
        tr('Pesanan tidak ditemukan.', 'Booking not found.'),
      );
    }
    if (alasan.trim().isEmpty) {
      throw PemesananException(
        tr('Pilih alasan pembatalan.', 'Please choose a cancellation reason.'),
      );
    }
    final tolak = alasanTidakBisaBatal(p);
    if (tolak != null) throw PemesananException(tolak);

    final sudahLunas = p.status == StatusPemesanan.aktif;
    final batal = p.copyWith(
      status: StatusPemesanan.dibatalkan,
      dibatalkanPada: sekarang(),
      alasanBatal: alasan.trim(),
    );
    _pemesanan[_pemesanan.indexWhere((x) => x.id == p.id)] = batal;
    _tutupPembayaranMenunggu(p.id, StatusPembayaran.gagal);
    // Pesanan LUNAS: catat pengajuan refund (status "diajukan").
    // Prosesnya belum otomatis; status berikutnya nanti diisi server.
    if (sudahLunas) {
      _refund.add(
        PengajuanRefund(
          id: _refund.fold(0, (m, r) => r.id > m ? r.id : m) + 1,
          pemesananId: p.id,
          jumlah: pembayaranTerakhir(p.id)?.jumlah ?? p.totalHarga,
          status: StatusRefund.diajukan,
          diajukanPada: sekarang(),
          alasan: alasan.trim(),
        ),
      );
    }
    final iTiket = _eTiket.indexWhere((e) => e.pemesananId == p.id);
    if (iTiket >= 0) {
      _eTiket[iTiket] = _eTiket[iTiket].copyWith(status: StatusTiket.hangus);
    }
    _notif.tambah(
      userId: p.userId,
      kategori: KategoriNotifikasi.konfirmasiPemesanan,
      kode: sudahLunas ? 'batal_lunas' : 'batal_belum_bayar',
      data: {'kode': p.kodeBooking},
      pemesananId: p.id,
    );
    _berubah();
    return batal;
  }

  // ------------------------------------------------------------ pembayaran
  /// Membuat percobaan pembayaran baru untuk sebuah pesanan.
  /// Statusnya selalu dimulai dari "menunggu".
  Future<Pembayaran> buatPembayaran(int pemesananId, String kodeMetode) async {
    // TODO: ganti dengan API Laravel (server meminta tagihan ke payment gateway)
    await Future.delayed(_jedaJaringan);
    final pesanan = ambilPemesanan(pemesananId);
    final metode = metodeDariKode(kodeMetode);
    if (pesanan == null) {
      throw PemesananException(
        tr('Pesanan tidak ditemukan.', 'Booking not found.'),
      );
    }
    if (metode == null) {
      throw PemesananException(
        tr('Metode pembayaran tidak valid.', 'Invalid payment method.'),
      );
    }
    if (pesanan.status == StatusPemesanan.aktif) {
      throw PemesananException(
        tr('Pesanan ini sudah lunas.', 'This booking is already paid.'),
      );
    }
    if (pesanan.status != StatusPemesanan.menungguPembayaran) {
      throw PemesananException(
        tr(
          'Pesanan ini berstatus ${pesanan.status.label} dan tidak dapat dibayar.',
          'This booking has status ${pesanan.status.labelTampil} and cannot be paid.',
        ),
      );
    }
    // Batalkan percobaan sebelumnya yang masih menunggu (ganti metode).
    _tutupPembayaranMenunggu(pemesananId, StatusPembayaran.gagal);

    final id = _pembayaran.length + 1;
    final sekarangIni = sekarang();
    // Bayar di lokasi: batas waktu = akhir hari kunjungan.
    final batas = metode.diLokasi
        ? pesanan.tanggalKunjungan.add(const Duration(hours: 23, minutes: 59))
        : sekarangIni.add(batasWaktuOnline);
    final pembayaran = Pembayaran(
      id: id,
      pemesananId: pemesananId,
      metode: metode.kode,
      nomorVa: metode.prefiksVa == null
          ? null
          : _nomorVaSimulasi(metode.prefiksVa!, pesanan),
      jumlah: pesanan.totalHarga,
      status: StatusPembayaran.menunggu,
      batasWaktu: batas,
    );
    _pembayaran.add(pembayaran);
    _notif.tambah(
      userId: pesanan.userId,
      kategori: KategoriNotifikasi.pembayaranMenunggu,
      kode: metode.diLokasi ? 'menunggu_lokasi' : 'menunggu_online',
      data: metode.diLokasi
          ? {'kode': pesanan.kodeBooking, 'wisata': pesanan.namaWisata}
          : {
              'kode': pesanan.kodeBooking,
              'total': '${pesanan.totalHarga}',
              'metode': metode.nama,
              'batas': batas.toIso8601String(),
            },
      pemesananId: pemesananId,
    );
    _ubahStatusPesanan(pemesananId, StatusPemesanan.menungguPembayaran);
    return pembayaran;
  }

  /// Pembayaran terakhir sebuah pesanan (null = belum memilih metode).
  /// Kalau sudah lewat batas waktu, status otomatis menjadi kedaluwarsa.
  Pembayaran? pembayaranTerakhir(int pemesananId) {
    _muat();
    for (var i = _pembayaran.length - 1; i >= 0; i--) {
      final b = _pembayaran[i];
      if (b.pemesananId != pemesananId) continue;
      if (b.status == StatusPembayaran.menunggu &&
          sekarang().isAfter(b.batasWaktu)) {
        _pembayaran[i] = b.copyWith(status: StatusPembayaran.kedaluwarsa);
        _simpan();
        return _pembayaran[i];
      }
      return b;
    }
    return null;
  }

  /// "Periksa status" ke server.
  /// TODO: ganti dengan API Laravel. Sekarang hanya membaca status lokal.
  Future<Pembayaran?> periksaStatus(int pemesananId) async {
    await Future.delayed(_jedaJaringan);
    return pembayaranTerakhir(pemesananId);
  }

  /// SIMULASI hasil pembayaran online (pengganti notifikasi payment gateway).
  /// [berhasil] true -> lunas & e-tiket terbit; false -> gagal.
  Future<Pembayaran> simulasikanHasil(
    int pemesananId, {
    required bool berhasil,
  }) async {
    await Future.delayed(_jedaJaringan);
    final b = pembayaranTerakhir(pemesananId);
    if (b == null || b.status != StatusPembayaran.menunggu) {
      throw PemesananException(
        tr(
          'Tidak ada pembayaran yang sedang menunggu.',
          'There is no pending payment.',
        ),
      );
    }
    final metode = metodeDariKode(b.metode);
    if (metode != null && metode.diLokasi) {
      throw PemesananException(
        tr(
          'Pembayaran di lokasi dikonfirmasi oleh petugas loket.',
          'Pay-at-location payments are confirmed by counter staff.',
        ),
      );
    }
    return berhasil ? _tandaiLunas(b) : _tandaiGagal(b);
  }

  /// SIMULASI petugas loket menerima pembayaran "Bayar di Lokasi".
  Future<Pembayaran> simulasikanKonfirmasiPetugas(int pemesananId) async {
    await Future.delayed(_jedaJaringan);
    final b = pembayaranTerakhir(pemesananId);
    final metode = b == null ? null : metodeDariKode(b.metode);
    if (b == null || metode == null || !metode.diLokasi) {
      throw PemesananException(
        tr(
          'Pesanan ini bukan pembayaran di lokasi.',
          'This booking is not a pay-at-location payment.',
        ),
      );
    }
    if (b.status != StatusPembayaran.menunggu) {
      throw PemesananException(
        tr(
          'Pembayaran ini tidak sedang menunggu.',
          'This payment is not pending.',
        ),
      );
    }
    return _tandaiLunas(b);
  }

  Pembayaran _tandaiLunas(Pembayaran b) {
    final lunas = b.copyWith(
      status: StatusPembayaran.berhasil,
      dibayarPada: sekarang(),
    );
    _ganti(lunas);
    _terbitkanETiket(b.pemesananId);
    final p = ambilPemesanan(b.pemesananId);
    if (p != null) {
      _notif.tambah(
        userId: p.userId,
        kategori: KategoriNotifikasi.pembayaranBerhasil,
        kode: 'bayar_berhasil',
        data: {
          'kode': p.kodeBooking,
          'wisata': p.namaWisata,
          'tanggal': p.tanggalKunjungan.toIso8601String(),
        },
        pemesananId: p.id,
      );
    }
    _ubahStatusPesanan(b.pemesananId, StatusPemesanan.aktif);
    return lunas;
  }

  Pembayaran _tandaiGagal(Pembayaran b) {
    final gagal = b.copyWith(status: StatusPembayaran.gagal);
    _ganti(gagal);
    final p = ambilPemesanan(b.pemesananId);
    if (p != null) {
      _notif.tambah(
        userId: p.userId,
        kategori: KategoriNotifikasi.pembayaranMenunggu,
        kode: 'bayar_gagal',
        data: {'kode': p.kodeBooking},
        pemesananId: p.id,
      );
    }
    _berubah();
    return gagal;
  }

  // ------------------------------------------------------------ e-tiket
  /// E-tiket hanya ada kalau pembayaran sudah berhasil.
  /// Pengajuan refund sebuah pesanan (null = tidak ada).
  /// TODO: ganti dengan API Laravel (status refund dari server).
  PengajuanRefund? ambilRefund(int pemesananId) {
    _muat();
    for (final r in _refund) {
      if (r.pemesananId == pemesananId) return r;
    }
    return null;
  }

  ETiket? ambilETiket(int pemesananId) {
    _muat();
    for (final e in _eTiket) {
      if (e.pemesananId == pemesananId) return e;
    }
    return null;
  }

  void _terbitkanETiket(int pemesananId) {
    if (ambilETiket(pemesananId) != null) return;
    final pesanan = ambilPemesanan(pemesananId)!;
    _eTiket.add(
      ETiket(
        id: _eTiket.length + 1,
        pemesananId: pemesananId,
        // Isi QR sengaja ditandai DEMO supaya tidak dianggap tiket resmi.
        kodeQr: 'DEMO-EXPLORE-INDONESIA|${pesanan.kodeBooking}|TIDAK-BERLAKU',
        status: StatusTiket.belumDigunakan,
        diterbitkanPada: sekarang(),
      ),
    );
  }

  // ------------------------------------------------------------ bantuan
  void _ganti(Pembayaran baru) {
    final i = _pembayaran.indexWhere((b) => b.id == baru.id);
    if (i >= 0) _pembayaran[i] = baru;
  }

  /// Tutup pembayaran yang masih menunggu (ganti metode / batal / lewat).
  void _tutupPembayaranMenunggu(int pemesananId, StatusPembayaran jadi) {
    for (var i = 0; i < _pembayaran.length; i++) {
      final b = _pembayaran[i];
      if (b.pemesananId == pemesananId &&
          b.status == StatusPembayaran.menunggu) {
        _pembayaran[i] = b.copyWith(status: jadi);
      }
    }
  }

  void _ubahStatusPesanan(int id, StatusPemesanan status) {
    final i = _pemesanan.indexWhere((p) => p.id == id);
    if (i >= 0) _pemesanan[i] = _pemesanan[i].copyWith(status: status);
    _berubah();
  }

  /// Nomor VA SIMULASI: awalan bank + 12 digit dari nomor telepon & id.
  /// Bukan nomor rekening sungguhan.
  String _nomorVaSimulasi(String prefiks, Pemesanan p) {
    final digit = p.teleponPemesan.replaceAll(RegExp(r'\D'), '');
    final ekor = (digit + p.id.toString().padLeft(4, '0'));
    return prefiks + ekor.substring(ekor.length - 12).padLeft(12, '0');
  }

  static DateTime _tanggalSaja(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Kosongkan semua data (dipakai di tes).
  @visibleForTesting
  void bersihkan() {
    _pemesanan.clear();
    _pembayaran.clear();
    _eTiket.clear();
    _refund.clear();
    _nomorUrut = 0;
    _dimuat = true;
    sekarang = DateTime.now;
    unawaited(PenyimpananLokal.hapus(_kunciSimpan));
    notifyListeners();
  }

  /// Lupakan isi memori supaya dibaca ulang dari penyimpanan
  /// (meniru halaman di-refresh, khusus tes).
  @visibleForTesting
  void muatUlang() {
    _pemesanan.clear();
    _pembayaran.clear();
    _eTiket.clear();
    _refund.clear();
    _nomorUrut = 0;
    _dimuat = false;
  }
}
