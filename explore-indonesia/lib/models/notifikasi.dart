import 'package:flutter/material.dart';

import 'json_bantu.dart';

/// Jenis notifikasi. Setiap jenis punya ikon & warna sendiri di layar.
enum KategoriNotifikasi {
  konfirmasiPemesanan('konfirmasi_pemesanan', 'Pesanan'),
  pembayaranBerhasil('pembayaran_berhasil', 'Pembayaran'),
  pembayaranMenunggu('pembayaran_menunggu', 'Pembayaran'),
  pengingatKunjungan('pengingat_kunjungan', 'Pengingat'),
  informasiAplikasi('informasi_aplikasi', 'Info');

  const KategoriNotifikasi(this.kode, this.kelompok);

  /// Kode yang disimpan (kolom `kategori`).
  final String kode;

  /// Nama kelompok untuk tombol saring di halaman Notifikasi.
  final String kelompok;

  IconData get ikon => switch (this) {
    konfirmasiPemesanan => Icons.confirmation_number_outlined,
    pembayaranBerhasil => Icons.check_circle_outline,
    pembayaranMenunggu => Icons.timer_outlined,
    pengingatKunjungan => Icons.event_available_outlined,
    informasiAplikasi => Icons.info_outline,
  };

  static KategoriNotifikasi dariKode(String? kode) => values.firstWhere(
    (k) => k.kode == kode,
    orElse: () => KategoriNotifikasi.informasiAplikasi,
  );
}

/// Asal notifikasi. Sekarang selalu [lokal] (dibuat aplikasi).
/// [server] disiapkan untuk notifikasi dari API Laravel nanti.
enum SumberNotifikasi {
  lokal('lokal'),
  server('server');

  const SumberNotifikasi(this.kode);
  final String kode;

  static SumberNotifikasi dariKode(String? kode) => values.firstWhere(
    (s) => s.kode == kode,
    orElse: () => SumberNotifikasi.lokal,
  );
}

/// Satu pemberitahuan untuk seorang pengguna.
///
/// SEKARANG: dibuat oleh aplikasi sendiri (lokal) saat pesanan/pembayaran
/// berubah. BELUM ada notifikasi dari server (push notification).
///
/// Teks yang tampil disusun dari [kode] + [data] (lihat
/// utils/teks_notifikasi.dart), sehingga mengikuti bahasa aktif.
/// [judul]/[isi] tetap disimpan sebagai cadangan (dan untuk notifikasi
/// server yang belum punya kode).
class Notifikasi {
  final int id;
  final int userId;
  final KategoriNotifikasi kategori;
  final String judul;
  final String isi;
  final DateTime waktu;
  final bool sudahDibaca;
  final int? pemesananId; // pesanan terkait (kalau ada), untuk dibuka
  final String? kunci; // pencegah notifikasi ganda (misal pengingat)

  /// Versi bahasa Inggris (cadangan untuk notifikasi tanpa kode).
  final String? judulEn;
  final String? isiEn;

  /// Jenis notifikasi, misal "pesanan_dibuat". null = notifikasi lama yang
  /// belum dikenali.
  final String? kode;

  /// Data untuk menyusun teks, misal {kode: EXP-2026-00001, wisata: ...}.
  final Map<String, String> data;

  final SumberNotifikasi sumber;

  const Notifikasi({
    required this.id,
    required this.userId,
    required this.kategori,
    required this.judul,
    required this.isi,
    required this.waktu,
    this.sudahDibaca = false,
    this.pemesananId,
    this.kunci,
    this.judulEn,
    this.isiEn,
    this.kode,
    this.data = const {},
    this.sumber = SumberNotifikasi.lokal,
  });

  Notifikasi _salin({
    bool? sudahDibaca,
    String? kode,
    Map<String, String>? data,
  }) => Notifikasi(
    id: id,
    userId: userId,
    kategori: kategori,
    judul: judul,
    isi: isi,
    waktu: waktu,
    sudahDibaca: sudahDibaca ?? this.sudahDibaca,
    pemesananId: pemesananId,
    kunci: kunci,
    judulEn: judulEn,
    isiEn: isiEn,
    kode: kode ?? this.kode,
    data: data ?? this.data,
    sumber: sumber,
  );

  Notifikasi tandaiDibaca() => _salin(sudahDibaca: true);

  /// Salinan dengan kode + data (dipakai saat memigrasi notifikasi lama).
  /// Status sudah/belum dibaca TIDAK berubah.
  Notifikasi denganKode(String kode, Map<String, String> data) =>
      _salin(kode: kode, data: data);

  factory Notifikasi.fromJson(Map<String, dynamic> json) => Notifikasi(
    id: keInt(json['id']),
    userId: keInt(json['user_id']),
    kategori: KategoriNotifikasi.dariKode(json['kategori']),
    judul: json['judul'] ?? '',
    isi: json['isi'] ?? '',
    waktu: keTanggal(json['created_at']),
    sudahDibaca: json['sudah_dibaca'] == true,
    pemesananId: json['pemesanan_id'] == null
        ? null
        : keInt(json['pemesanan_id']),
    kunci: json['kunci'],
    judulEn: json['judul_en'],
    isiEn: json['isi_en'],
    kode: json['kode'],
    data: {
      for (final e in (json['data'] as Map? ?? const {}).entries)
        '${e.key}': '${e.value}',
    },
    sumber: SumberNotifikasi.dariKode(json['sumber']),
  );

  /// Membaca satu baris tabel `notifikasi` dari API Laravel kita
  /// (judul, pesan, tujuan, tanggal) sebagai PENGUMUMAN dari admin.
  ///
  /// - [id] dibuat NEGATIF (id server 2 -> -2) supaya tidak pernah sama
  ///   dengan id notifikasi lokal (1, 2, 3, ...).
  /// - Tabel di server tidak mencatat "sudah dibaca"; nilainya diberikan
  ///   dari penyimpanan lokal per akun.
  /// - [kode] kosong -> teks yang tampil = judul & pesan apa adanya.
  factory Notifikasi.dariApi(
    Map<String, dynamic> json, {
    required int userId,
    bool sudahDibaca = false,
  }) => Notifikasi(
    id: -keInt(json['id']),
    userId: userId,
    kategori: KategoriNotifikasi.informasiAplikasi,
    judul: json['judul'] ?? '',
    isi: json['pesan'] ?? '',
    waktu: keTanggal(json['tanggal']),
    sudahDibaca: sudahDibaca,
    sumber: SumberNotifikasi.server,
  );

  /// Id baris di tabel server (hanya untuk notifikasi dari server).
  int get idServer => -id;

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'kategori': kategori.kode,
    'judul': judul,
    'isi': isi,
    'created_at': waktu.toIso8601String(),
    'sudah_dibaca': sudahDibaca,
    'pemesanan_id': pemesananId,
    'kunci': kunci,
    'judul_en': judulEn,
    'isi_en': isiEn,
    'kode': kode,
    'data': data,
    'sumber': sumber.kode,
  };
}
