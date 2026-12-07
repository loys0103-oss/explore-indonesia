import 'json_bantu.dart';
import 'pesanan_server.dart';
import 'wisata.dart';

/// Data untuk fitur Mode Perjalanan Offline.
///
/// Perumpamaan: seperti memfotokopi brosur wisata dan tiket sebelum
/// berangkat ke daerah tanpa sinyal. Salinannya disimpan di HP/browser
/// (lihat OfflineRepository), jadi tetap bisa dibaca tanpa internet.
///
/// Yang TIDAK disimpan: kata sandi, token login, email, dan nomor HP.

/// Satu rencana perjalanan = satu pesanan milik pengguna untuk destinasi
/// ini (tanggal kunjungan, jumlah orang, status dari server).
class RencanaOffline {
  const RencanaOffline({
    required this.pesananId,
    required this.kode,
    required this.tglKunjung,
    required this.tanggalKunjungan,
    required this.jumlah,
    required this.total,
    required this.status,
  });

  final int pesananId;
  final String kode; // '#EXP-2026-483920'
  final String tglKunjung; // teks dari server, mis. '20 November 2026'
  final DateTime? tanggalKunjungan;
  final int jumlah; // orang
  final int total; // rupiah
  final String status; // status TERAKHIR dari server, mis. 'Dikonfirmasi'

  factory RencanaOffline.dariPesanan(PesananServer p) => RencanaOffline(
    pesananId: p.id,
    kode: p.kode,
    tglKunjung: p.tglKunjung,
    tanggalKunjungan: p.tanggalKunjungan,
    jumlah: p.jumlah,
    total: p.total,
    status: p.status,
  );

  factory RencanaOffline.fromJson(Map<String, dynamic> json) => RencanaOffline(
    pesananId: keInt(json['pesananId']),
    kode: json['kode'] as String? ?? '',
    tglKunjung: json['tglKunjung'] as String? ?? '',
    tanggalKunjungan: keTanggalAtauNull(json['tanggalKunjungan']),
    jumlah: keInt(json['jumlah']),
    total: keInt(json['total']),
    status: json['status'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'pesananId': pesananId,
    'kode': kode,
    'tglKunjung': tglKunjung,
    'tanggalKunjungan': tanggalKunjungan?.toIso8601String(),
    'jumlah': jumlah,
    'total': total,
    'status': status,
  };
}

/// Salinan informasi satu destinasi wisata.
class DestinasiOffline {
  const DestinasiOffline({
    required this.id,
    required this.nama,
    required this.lokasi,
    required this.alamat,
    required this.deskripsi,
    required this.jamOperasional,
    required this.latitude,
    required this.longitude,
    required this.fotoUtama,
    required this.namaKategori,
    required this.rencana,
    required this.diunduhPada,
    required this.diperbaruiPada,
    this.kontak = '',
  });

  final int id;
  final String nama;
  final String lokasi;
  final String alamat;
  final String deskripsi;
  final String jamOperasional;
  final double latitude;
  final double longitude;
  final String fotoUtama;
  final String namaKategori;

  /// Kontak pengelola dari server (kolom `kontak`). Kosong = belum diisi admin.
  final String kontak;

  /// Pesanan pengguna untuk destinasi ini (kosong = belum ada rencana).
  final List<RencanaOffline> rencana;

  final DateTime diunduhPada;

  /// Terakhir kali isinya disamakan dengan data server.
  final DateTime diperbaruiPada;

  bool get punyaKoordinat => latitude != 0 || longitude != 0;

  factory DestinasiOffline.dariWisata(
    Wisata w, {
    required String namaKategori,
    required List<RencanaOffline> rencana,
    required DateTime diunduhPada,
    required DateTime diperbaruiPada,
  }) => DestinasiOffline(
    id: w.id,
    nama: w.nama,
    lokasi: w.lokasi,
    alamat: w.alamat,
    deskripsi: w.deskripsi,
    jamOperasional: w.jamOperasional,
    latitude: w.latitude,
    longitude: w.longitude,
    fotoUtama: w.fotoUtama,
    namaKategori: namaKategori,
    rencana: rencana,
    diunduhPada: diunduhPada,
    diperbaruiPada: diperbaruiPada,
    kontak: w.kontak,
  );

  factory DestinasiOffline.fromJson(Map<String, dynamic> json) =>
      DestinasiOffline(
        id: keInt(json['id']),
        nama: json['nama'] as String? ?? '',
        lokasi: json['lokasi'] as String? ?? '',
        alamat: json['alamat'] as String? ?? '',
        deskripsi: json['deskripsi'] as String? ?? '',
        jamOperasional: json['jamOperasional'] as String? ?? '',
        latitude: keDouble(json['latitude']),
        longitude: keDouble(json['longitude']),
        fotoUtama: json['fotoUtama'] as String? ?? '',
        namaKategori: json['namaKategori'] as String? ?? '',
        rencana: [
          for (final r in json['rencana'] as List? ?? const [])
            if (r is Map) RencanaOffline.fromJson(Map<String, dynamic>.from(r)),
        ],
        diunduhPada: keTanggal(json['diunduhPada']),
        diperbaruiPada: keTanggal(json['diperbaruiPada']),
        kontak: json['kontak'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'lokasi': lokasi,
    'alamat': alamat,
    'deskripsi': deskripsi,
    'jamOperasional': jamOperasional,
    'latitude': latitude,
    'longitude': longitude,
    'fotoUtama': fotoUtama,
    'namaKategori': namaKategori,
    'kontak': kontak,
    'rencana': [for (final r in rencana) r.toJson()],
    'diunduhPada': diunduhPada.toIso8601String(),
    'diperbaruiPada': diperbaruiPada.toIso8601String(),
  };
}

/// Salinan satu e-tiket yang SUDAH diterbitkan server.
///
/// Status tiket ([status], [berlaku]) selalu salinan jawaban server yang
/// terakhir. Aplikasi TIDAK PERNAH mengubahnya menjadi "Berlaku" sendiri.
class TiketOffline {
  const TiketOffline({
    required this.pesananId,
    required this.destinasiId,
    required this.kode,
    required this.destinasi,
    required this.tglKunjung,
    required this.tanggalKunjungan,
    required this.jumlah,
    required this.nama,
    required this.status,
    required this.berlaku,
    required this.isiQr,
    required this.disimpanPada,
    required this.diverifikasiPada,
  });

  final int pesananId;
  final int? destinasiId;
  final String kode;
  final String destinasi;
  final String tglKunjung;
  final DateTime? tanggalKunjungan;
  final int jumlah;
  final String nama;
  final String status;
  final bool berlaku;
  final String isiQr;
  final DateTime disimpanPada;

  /// Terakhir kali status tiket dicek ke server.
  final DateTime diverifikasiPada;

  factory TiketOffline.dariServer(
    ETiketServer t, {
    required int pesananId,
    required int? destinasiId,
    required DateTime disimpanPada,
    required DateTime diverifikasiPada,
  }) => TiketOffline(
    pesananId: pesananId,
    destinasiId: destinasiId,
    kode: t.kode,
    destinasi: t.destinasi,
    tglKunjung: t.tglKunjung,
    tanggalKunjungan: t.tanggalKunjungan,
    jumlah: t.jumlah,
    nama: t.nama,
    status: t.status,
    berlaku: t.berlaku,
    isiQr: t.isiQr,
    disimpanPada: disimpanPada,
    diverifikasiPada: diverifikasiPada,
  );

  /// Server tidak lagi memberi e-tiket (mis. pesanan dibatalkan admin):
  /// status ikut jawaban server dan tiket ditandai tidak berlaku.
  TiketOffline denganStatusServer(String statusBaru, DateTime waktu) =>
      TiketOffline(
        pesananId: pesananId,
        destinasiId: destinasiId,
        kode: kode,
        destinasi: destinasi,
        tglKunjung: tglKunjung,
        tanggalKunjungan: tanggalKunjungan,
        jumlah: jumlah,
        nama: nama,
        status: statusBaru,
        berlaku: false,
        isiQr: isiQr,
        disimpanPada: disimpanPada,
        diverifikasiPada: waktu,
      );

  factory TiketOffline.fromJson(Map<String, dynamic> json) => TiketOffline(
    pesananId: keInt(json['pesananId']),
    destinasiId: json['destinasiId'] == null
        ? null
        : keInt(json['destinasiId']),
    kode: json['kode'] as String? ?? '',
    destinasi: json['destinasi'] as String? ?? '',
    tglKunjung: json['tglKunjung'] as String? ?? '',
    tanggalKunjungan: keTanggalAtauNull(json['tanggalKunjungan']),
    jumlah: keInt(json['jumlah']),
    nama: json['nama'] as String? ?? '',
    status: json['status'] as String? ?? '',
    berlaku: json['berlaku'] == true,
    isiQr: json['isiQr'] as String? ?? '',
    disimpanPada: keTanggal(json['disimpanPada']),
    diverifikasiPada: keTanggal(json['diverifikasiPada']),
  );

  Map<String, dynamic> toJson() => {
    'pesananId': pesananId,
    'destinasiId': destinasiId,
    'kode': kode,
    'destinasi': destinasi,
    'tglKunjung': tglKunjung,
    'tanggalKunjungan': tanggalKunjungan?.toIso8601String(),
    'jumlah': jumlah,
    'nama': nama,
    'status': status,
    'berlaku': berlaku,
    'isiQr': isiQr,
    'disimpanPada': disimpanPada.toIso8601String(),
    'diverifikasiPada': diverifikasiPada.toIso8601String(),
  };
}
