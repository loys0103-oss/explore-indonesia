// Data fitur "Rencana Liburan Bersama" dari API Laravel
// (RencanaController, Langkah 2 di backend).

/// Satu anggota grup. Server hanya mengirim nama & peran (tanpa email/HP).
class AnggotaRencana {
  const AnggotaRencana({
    required this.penggunaId,
    required this.nama,
    required this.peran,
  });

  final int penggunaId;
  final String nama;

  /// "Pembuat" atau "Anggota".
  final String peran;

  bool get pembuat => peran == 'Pembuat';

  factory AnggotaRencana.dariJson(Map<String, dynamic> j) => AnggotaRencana(
    penggunaId: (j['pengguna_id'] as num).toInt(),
    nama: (j['nama'] as String?) ?? '-',
    peran: (j['peran'] as String?) ?? 'Anggota',
  );
}

/// Satu grup Rencana Liburan Bersama.
/// Di halaman daftar, [anggota] kosong (hanya [jumlahAnggota] yang terisi).
class Rencana {
  const Rencana({
    required this.id,
    required this.nama,
    required this.kodeUndangan,
    required this.saya,
    required this.jumlahAnggota,
    this.tanggalMulai,
    this.tanggalSelesai,
    this.anggota = const [],
    this.destinasiTerpilih,
  });

  /// Nama destinasi final yang ditetapkan pembuat (kosong = voting dibuka).
  final String? destinasiTerpilih;

  final int id;
  final String nama;
  final DateTime? tanggalMulai;
  final DateTime? tanggalSelesai;

  /// Kode acak untuk tautan undangan, mis. "K7P2QX9A".
  final String kodeUndangan;

  /// Peran saya di grup ini: "Pembuat" atau "Anggota".
  final String saya;
  final int jumlahAnggota;
  final List<AnggotaRencana> anggota;

  bool get sayaPembuat => saya == 'Pembuat';

  factory Rencana.dariJson(Map<String, dynamic> j) => Rencana(
    id: (j['id'] as num).toInt(),
    nama: j['nama'] as String,
    tanggalMulai: _tanggal(j['tanggal_mulai']),
    tanggalSelesai: _tanggal(j['tanggal_selesai']),
    kodeUndangan: j['kode_undangan'] as String,
    saya: (j['peran_saya'] as String?) ?? 'Anggota',
    jumlahAnggota: (j['jumlah_anggota'] as num?)?.toInt() ?? 0,
    anggota: [
      for (final a in (j['anggota'] as List?) ?? const [])
        AnggotaRencana.dariJson(a as Map<String, dynamic>),
    ],
    destinasiTerpilih: j['destinasi_terpilih'] as String?,
  );
}

/// Isi undangan yang dilihat SEBELUM bergabung.
class PratinjauUndangan {
  const PratinjauUndangan({
    required this.id,
    required this.nama,
    required this.pembuat,
    required this.jumlahAnggota,
    required this.sudahAnggota,
    this.tanggalMulai,
    this.tanggalSelesai,
  });

  final int id;
  final String nama;
  final String pembuat;
  final int jumlahAnggota;
  final bool sudahAnggota;
  final DateTime? tanggalMulai;
  final DateTime? tanggalSelesai;

  factory PratinjauUndangan.dariJson(Map<String, dynamic> j) =>
      PratinjauUndangan(
        id: (j['id'] as num).toInt(),
        nama: j['nama'] as String,
        pembuat: (j['pembuat'] as String?) ?? '-',
        jumlahAnggota: (j['jumlah_anggota'] as num?)?.toInt() ?? 0,
        sudahAnggota: j['sudah_anggota'] == true,
        tanggalMulai: _tanggal(j['tanggal_mulai']),
        tanggalSelesai: _tanggal(j['tanggal_selesai']),
      );
}

/// Destinasi yang diusulkan seorang anggota (UsulanController, Langkah 3
/// di backend). Daftar dari server sudah urut: suara terbanyak dulu.
class UsulanDestinasi {
  const UsulanDestinasi({
    required this.id,
    required this.destinasiId,
    required this.namaDestinasi,
    required this.provinsi,
    required this.kategori,
    required this.harga,
    required this.rating,
    required this.foto,
    required this.pengusulId,
    required this.namaPengusul,
    required this.jumlahSuara,
    required this.sayaMemilih,
    required this.pemilih,
    this.catatan,
    this.terpilih = false,
    this.votingDitutup = false,
  });

  /// Usulan ini ditetapkan pembuat sebagai destinasi FINAL.
  final bool terpilih;

  /// Voting grup ini sudah ditutup (sudah ada destinasi final).
  final bool votingDitutup;

  final int id;
  final int destinasiId;
  final String namaDestinasi;
  final String provinsi;
  final String kategori;
  final int harga;
  final double rating;

  /// Alamat foto siap pakai untuk GambarWisata (aset contoh atau URL).
  final String foto;
  final int pengusulId;
  final String namaPengusul;
  final String? catatan;
  final int jumlahSuara;

  /// Apakah saya sudah memberi suara untuk usulan ini.
  final bool sayaMemilih;

  /// Nama anggota yang sudah memilih, urut dari yang paling awal.
  final List<String> pemilih;

  factory UsulanDestinasi.dariJson(Map<String, dynamic> j) {
    final d = (j['destinasi'] as Map<String, dynamic>?) ?? const {};
    final p = (j['pengusul'] as Map<String, dynamic>?) ?? const {};
    final foto = ((d['foto'] as String?) ?? '').trim();
    return UsulanDestinasi(
      id: (j['id'] as num).toInt(),
      destinasiId: (d['id'] as num?)?.toInt() ?? 0,
      namaDestinasi: (d['nama'] as String?) ?? '-',
      provinsi: (d['provinsi'] as String?) ?? '',
      kategori: (d['kategori'] as String?) ?? '',
      harga: (d['harga'] as num?)?.toInt() ?? 0,
      rating: (d['rating'] as num?)?.toDouble() ?? 0,
      // Sama dengan Wisata.dariDestinasiApi: nama file -> aset contoh.
      foto: foto.isEmpty
          ? ''
          : foto.startsWith('http')
          ? foto
          : 'assets/images/contoh/$foto',
      pengusulId: (p['pengguna_id'] as num?)?.toInt() ?? 0,
      namaPengusul: (p['nama'] as String?) ?? '-',
      catatan: j['catatan'] as String?,
      jumlahSuara: (j['jumlah_suara'] as num?)?.toInt() ?? 0,
      sayaMemilih: j['saya_memilih'] == true,
      terpilih: j['terpilih'] == true,
      votingDitutup: j['voting_ditutup'] == true,
      pemilih: [
        for (final x in (j['pemilih'] as List?) ?? const [])
          ((x as Map)['nama'] as String?) ?? '-',
      ],
    );
  }
}

/// Satu catatan pengeluaran bersama (PengeluaranController, Langkah 4
/// di backend), mis. "Tiket pesawat" Rp3.000.000 dibayar Budi.
class PengeluaranRencana {
  const PengeluaranRencana({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.jumlah,
    required this.pembayarId,
    required this.namaPembayar,
    required this.bisaDiubah,
    this.tanggal,
  });

  /// Pilihan kategori (sama dengan PengeluaranRencana::KATEGORI di Laravel).
  static const semuaKategori = [
    'Transportasi',
    'Penginapan',
    'Makan',
    'Tiket',
    'Lainnya',
  ];

  final int id;
  final String judul;
  final String kategori;
  final int jumlah;
  final DateTime? tanggal;
  final int pembayarId;
  final String namaPembayar;

  /// Saya pembayarnya atau pembuat grup -> boleh ubah/hapus.
  final bool bisaDiubah;

  factory PengeluaranRencana.dariJson(Map<String, dynamic> j) {
    final p = (j['pembayar'] as Map<String, dynamic>?) ?? const {};
    return PengeluaranRencana(
      id: (j['id'] as num).toInt(),
      judul: (j['judul'] as String?) ?? '-',
      kategori: (j['kategori'] as String?) ?? 'Lainnya',
      jumlah: (j['jumlah'] as num?)?.toInt() ?? 0,
      tanggal: _tanggal(j['tanggal']),
      pembayarId: (p['pengguna_id'] as num?)?.toInt() ?? 0,
      namaPembayar: (p['nama'] as String?) ?? 'Mantan anggota',
      bisaDiubah: j['bisa_diubah'] == true,
    );
  }
}

/// Posisi uang satu orang di pembagian biaya.
class SaldoAnggota {
  const SaldoAnggota({
    required this.penggunaId,
    required this.nama,
    required this.masihAnggota,
    required this.sudahBayar,
    required this.bagian,
    required this.saldo,
    this.sudahTransfer = 0,
  });

  /// Bersih transfer yang sudah ditandai lunas:
  /// plus = sudah mengirim uang, minus = sudah menerima uang.
  final int sudahTransfer;

  final int penggunaId;
  final String nama;
  final bool masihAnggota;

  /// Total yang sudah ia bayarkan untuk grup.
  final int sudahBayar;

  /// Bagian yang seharusnya ia tanggung.
  final int bagian;

  /// sudahBayar - bagian. Plus = akan menerima uang, minus = masih utang.
  final int saldo;

  factory SaldoAnggota.dariJson(Map<String, dynamic> j) => SaldoAnggota(
    penggunaId: (j['pengguna_id'] as num).toInt(),
    nama: (j['nama'] as String?) ?? '-',
    masihAnggota: j['masih_anggota'] != false,
    sudahBayar: (j['sudah_bayar'] as num?)?.toInt() ?? 0,
    bagian: (j['bagian'] as num?)?.toInt() ?? 0,
    saldo: (j['saldo'] as num?)?.toInt() ?? 0,
    sudahTransfer: (j['sudah_transfer'] as num?)?.toInt() ?? 0,
  );
}

/// Satu transfer untuk melunasi: [dari] membayar [jumlah] ke [ke].
class Penyelesaian {
  const Penyelesaian({
    required this.dariId,
    required this.dari,
    required this.keId,
    required this.ke,
    required this.jumlah,
  });

  final int dariId;
  final String dari;
  final int keId;
  final String ke;
  final int jumlah;

  factory Penyelesaian.dariJson(Map<String, dynamic> j) {
    final d = (j['dari'] as Map<String, dynamic>?) ?? const {};
    final k = (j['ke'] as Map<String, dynamic>?) ?? const {};
    return Penyelesaian(
      dariId: (d['pengguna_id'] as num?)?.toInt() ?? 0,
      dari: (d['nama'] as String?) ?? '-',
      keId: (k['pengguna_id'] as num?)?.toInt() ?? 0,
      ke: (k['nama'] as String?) ?? '-',
      jumlah: (j['jumlah'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Transfer yang sudah DITANDAI LUNAS: [dari] sudah mengirim [jumlah] ke [ke].
class PelunasanRencana {
  const PelunasanRencana({
    required this.id,
    required this.dariId,
    required this.dari,
    required this.keId,
    required this.ke,
    required this.jumlah,
    required this.bisaDibatalkan,
    this.dibuat,
  });

  final int id;
  final int dariId;
  final String dari;
  final int keId;
  final String ke;
  final int jumlah;
  final DateTime? dibuat;

  /// Saya pengirim, penerima, atau pembuat grup -> boleh membatalkan.
  final bool bisaDibatalkan;

  factory PelunasanRencana.dariJson(Map<String, dynamic> j) {
    final d = (j['dari'] as Map<String, dynamic>?) ?? const {};
    final k = (j['ke'] as Map<String, dynamic>?) ?? const {};
    return PelunasanRencana(
      id: (j['id'] as num).toInt(),
      dariId: (d['pengguna_id'] as num?)?.toInt() ?? 0,
      dari: (d['nama'] as String?) ?? 'Mantan anggota',
      keId: (k['pengguna_id'] as num?)?.toInt() ?? 0,
      ke: (k['nama'] as String?) ?? 'Mantan anggota',
      jumlah: (j['jumlah'] as num?)?.toInt() ?? 0,
      dibuat: _tanggal(j['dibuat'])?.toLocal(),
      bisaDibatalkan: j['bisa_dibatalkan'] == true,
    );
  }
}

/// Jawaban server untuk halaman Biaya Bersama: daftar + hasil pembagian.
class RingkasanBiayaBersama {
  const RingkasanBiayaBersama({
    required this.daftar,
    required this.total,
    required this.jumlahAnggota,
    required this.perOrang,
    required this.orang,
    required this.penyelesaian,
    this.pelunasan = const [],
    this.semuaLunas = false,
  });

  /// Riwayat transfer yang sudah ditandai lunas (terbaru dulu).
  final List<PelunasanRencana> pelunasan;

  /// Ada pengeluaran, dan tidak ada lagi yang perlu transfer.
  final bool semuaLunas;

  final List<PengeluaranRencana> daftar;
  final int total;
  final int jumlahAnggota;

  /// Bagian dasar tiap anggota (sisa pembagian ditanggung anggota paling awal).
  final int perOrang;
  final List<SaldoAnggota> orang;

  /// Siapa transfer ke siapa supaya semuanya lunas.
  final List<Penyelesaian> penyelesaian;

  factory RingkasanBiayaBersama.dariJson(Map<String, dynamic> j) {
    final b = (j['pembagian'] as Map<String, dynamic>?) ?? const {};
    return RingkasanBiayaBersama(
      daftar: [
        for (final x in (j['daftar'] as List?) ?? const [])
          PengeluaranRencana.dariJson(x as Map<String, dynamic>),
      ],
      total: (b['total'] as num?)?.toInt() ?? 0,
      jumlahAnggota: (b['jumlah_anggota'] as num?)?.toInt() ?? 0,
      perOrang: (b['per_orang'] as num?)?.toInt() ?? 0,
      orang: [
        for (final x in (b['orang'] as List?) ?? const [])
          SaldoAnggota.dariJson(x as Map<String, dynamic>),
      ],
      penyelesaian: [
        for (final x in (b['penyelesaian'] as List?) ?? const [])
          Penyelesaian.dariJson(x as Map<String, dynamic>),
      ],
      pelunasan: [
        for (final x in (j['pelunasan'] as List?) ?? const [])
          PelunasanRencana.dariJson(x as Map<String, dynamic>),
      ],
      semuaLunas: b['semua_lunas'] == true,
    );
  }
}

/// '2026-12-20' -> DateTime. Kosong/salah -> null.
DateTime? _tanggal(Object? nilai) =>
    nilai is String ? DateTime.tryParse(nilai) : null;
