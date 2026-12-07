import 'json_bantu.dart';

/// Satu tempat yang akan dikunjungi di dalam sebuah rencana perjalanan.
///
/// Perumpamaan: satu baris di buku agenda liburan,
///   "Hari 2 - Candi Borobudur - tiket Rp 50.000 - catatan: datang pagi".
///
/// Data destinasi (nama, lokasi, foto, harga tiket) DISALIN saat
/// ditambahkan, supaya rencana tetap bisa dibuka walaupun data destinasi
/// sedang gagal dimuat dari server.
class KunjunganRencana {
  const KunjunganRencana({
    required this.id,
    required this.wisataId,
    required this.namaWisata,
    required this.lokasi,
    required this.fotoUtama,
    required this.hargaTiket,
    required this.hari,
    this.biayaTransportasi = 0,
    this.biayaMakan = 0,
    this.catatan = '',
  });

  final int id;
  final int wisataId;
  final String namaWisata;
  final String lokasi;
  final String fotoUtama;

  /// Harga tiket PER ORANG (rupiah), diambil dari halaman destinasi.
  final int hargaTiket;

  /// Hari ke berapa (mulai dari 1).
  final int hari;

  /// Perkiraan biaya transportasi PER ORANG untuk kunjungan ini.
  final int biayaTransportasi;

  /// Perkiraan biaya makan PER ORANG untuk kunjungan ini.
  final int biayaMakan;

  final String catatan;

  /// Total perkiraan biaya kunjungan ini untuk satu orang.
  int get biayaPerOrang => hargaTiket + biayaTransportasi + biayaMakan;

  KunjunganRencana salinDengan({
    int? hari,
    int? biayaTransportasi,
    int? biayaMakan,
    String? catatan,
  }) => KunjunganRencana(
    id: id,
    wisataId: wisataId,
    namaWisata: namaWisata,
    lokasi: lokasi,
    fotoUtama: fotoUtama,
    hargaTiket: hargaTiket,
    hari: hari ?? this.hari,
    biayaTransportasi: biayaTransportasi ?? this.biayaTransportasi,
    biayaMakan: biayaMakan ?? this.biayaMakan,
    catatan: catatan ?? this.catatan,
  );

  factory KunjunganRencana.fromJson(Map<String, dynamic> json) =>
      KunjunganRencana(
        id: keInt(json['id']),
        wisataId: keInt(json['wisata_id']),
        namaWisata: json['nama_wisata'] ?? '',
        lokasi: json['lokasi'] ?? '',
        fotoUtama: json['foto_utama'] ?? '',
        hargaTiket: keInt(json['harga_tiket']),
        hari: keInt(json['hari']) < 1 ? 1 : keInt(json['hari']),
        biayaTransportasi: keInt(json['biaya_transportasi']),
        biayaMakan: keInt(json['biaya_makan']),
        catatan: json['catatan'] ?? '',
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'wisata_id': wisataId,
    'nama_wisata': namaWisata,
    'lokasi': lokasi,
    'foto_utama': fotoUtama,
    'harga_tiket': hargaTiket,
    'hari': hari,
    'biaya_transportasi': biayaTransportasi,
    'biaya_makan': biayaMakan,
    'catatan': catatan,
  };
}

/// Ringkasan biaya sebuah rencana (semua angka dalam rupiah).
class RingkasanBiaya {
  const RingkasanBiaya({
    required this.tiket,
    required this.transportasi,
    required this.makan,
    required this.jumlahOrang,
    required this.anggaranPerOrang,
  });

  // Ketiga angka ini PER ORANG.
  final int tiket;
  final int transportasi;
  final int makan;

  final int jumlahOrang;
  final int anggaranPerOrang; // 0 = tidak diisi

  int get totalPerOrang => tiket + transportasi + makan;
  int get totalSemuaOrang => totalPerOrang * jumlahOrang;
  int get anggaranSemuaOrang => anggaranPerOrang * jumlahOrang;

  bool get adaAnggaran => anggaranPerOrang > 0;

  /// Sisa anggaran per orang. Negatif = biaya melebihi anggaran.
  int get sisaPerOrang => anggaranPerOrang - totalPerOrang;

  bool get melebihiAnggaran => adaAnggaran && sisaPerOrang < 0;

  /// 0.0 - 1.0 (bisa lebih dari 1 kalau melebihi anggaran).
  double get persenTerpakai =>
      adaAnggaran ? totalPerOrang / anggaranPerOrang : 0;
}

/// Sebuah rencana perjalanan, misal
/// "Liburan Yogyakarta 3 hari, anggaran Rp1 juta per orang".
///
/// Urutan kunjungan di dalam satu hari = urutan di daftar [kunjungan].
class RencanaPerjalanan {
  const RencanaPerjalanan({
    required this.id,
    required this.judul,
    required this.tanggalMulai,
    required this.jumlahHari,
    this.jumlahOrang = 1,
    this.anggaranPerOrang = 0,
    this.kunjungan = const [],
    required this.dibuatPada,
  });

  final int id;
  final String judul;
  final DateTime tanggalMulai;
  final int jumlahHari; // minimal 1
  final int jumlahOrang; // minimal 1
  final int anggaranPerOrang; // rupiah, 0 = tidak diisi
  final List<KunjunganRencana> kunjungan;
  final DateTime dibuatPada;

  /// Batas wajar supaya isian tidak aneh.
  static const maksHari = 30;
  static const maksOrang = 50;

  /// Tanggal hari ke-[hari] (hari pertama = tanggalMulai).
  DateTime tanggalHari(int hari) => DateTime(
    tanggalMulai.year,
    tanggalMulai.month,
    tanggalMulai.day + (hari - 1),
  );

  DateTime get tanggalSelesai => tanggalHari(jumlahHari);

  /// Kunjungan pada hari tertentu, sesuai urutan kunjungan.
  List<KunjunganRencana> kunjunganHari(int hari) =>
      [for (final k in kunjungan) if (k.hari == hari) k];

  /// Apakah destinasi ini sudah ada di rencana?
  bool berisiWisata(int wisataId) => kunjungan.any((k) => k.wisataId == wisataId);

  RingkasanBiaya get biaya {
    var tiket = 0, transportasi = 0, makan = 0;
    for (final k in kunjungan) {
      tiket += k.hargaTiket;
      transportasi += k.biayaTransportasi;
      makan += k.biayaMakan;
    }
    return RingkasanBiaya(
      tiket: tiket,
      transportasi: transportasi,
      makan: makan,
      jumlahOrang: jumlahOrang,
      anggaranPerOrang: anggaranPerOrang,
    );
  }

  RencanaPerjalanan salinDengan({
    String? judul,
    DateTime? tanggalMulai,
    int? jumlahHari,
    int? jumlahOrang,
    int? anggaranPerOrang,
    List<KunjunganRencana>? kunjungan,
  }) {
    final hariBaru = jumlahHari ?? this.jumlahHari;
    return RencanaPerjalanan(
      id: id,
      judul: judul ?? this.judul,
      tanggalMulai: tanggalMulai ?? this.tanggalMulai,
      jumlahHari: hariBaru,
      jumlahOrang: jumlahOrang ?? this.jumlahOrang,
      anggaranPerOrang: anggaranPerOrang ?? this.anggaranPerOrang,
      // Kalau jumlah hari dikurangi, kunjungan di hari yang hilang
      // dipindah ke hari terakhir (tidak ikut terhapus).
      kunjungan: [
        for (final k in kunjungan ?? this.kunjungan)
          k.hari > hariBaru ? k.salinDengan(hari: hariBaru) : k,
      ],
      dibuatPada: dibuatPada,
    );
  }

  factory RencanaPerjalanan.fromJson(Map<String, dynamic> json) {
    final hari = keInt(json['jumlah_hari']).clamp(1, maksHari);
    return RencanaPerjalanan(
      id: keInt(json['id']),
      judul: json['judul'] ?? '',
      tanggalMulai: keTanggal(json['tanggal_mulai']),
      jumlahHari: hari,
      jumlahOrang: keInt(json['jumlah_orang']).clamp(1, maksOrang),
      anggaranPerOrang: keInt(json['anggaran_per_orang']),
      kunjungan: [
        for (final k in (json['kunjungan'] as List? ?? const []))
          if (k is Map<String, dynamic>) KunjunganRencana.fromJson(k),
      ],
      dibuatPada: keTanggal(json['dibuat_pada']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'judul': judul,
    'tanggal_mulai': tanggalMulai.toIso8601String(),
    'jumlah_hari': jumlahHari,
    'jumlah_orang': jumlahOrang,
    'anggaran_per_orang': anggaranPerOrang,
    'kunjungan': [for (final k in kunjungan) k.toJson()],
    'dibuat_pada': dibuatPada.toIso8601String(),
  };
}
