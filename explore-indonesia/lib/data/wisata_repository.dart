import '../models/detail_wisata.dart';
import '../models/filter_wisata.dart';
import '../models/kategori.dart';
import '../models/wisata.dart';
import 'data_contoh.dart';
import 'data_contoh_detail.dart';
import 'istilah_pencarian.dart';
import 'sumber_wisata.dart';

/// Repository = "petugas gudang" untuk data wisata.
///
/// Halaman tidak perlu tahu dari mana data berasal. Halaman cukup
/// meminta ke petugas ini, misalnya `WisataRepository().ambilSemua()`.
///
/// Daftar wisata diambil dari [sumber]:
/// - aplikasi: [SumberWisataApi] -> API Laravel (GET /api/destinasi)
/// - tes:      [SumberWisataLokal] -> data contoh (lihat test/flutter_test_config.dart)
///
/// Kategori & subkategori masih dari data contoh (belum ada tabelnya di
/// Laravel). Data pelengkap halaman Detail (galeri, fasilitas, tiket,
/// aktivitas, kuliner sekitar, ulasan) juga masih dari data contoh,
/// dicocokkan lewat NAMA destinasi (lihat [cocokkanWisataLokal]).
class WisataRepository {
  /// Sumber daftar wisata yang dipakai semua halaman.
  static SumberWisata sumber = SumberWisataApi();

  // Jeda pura-pura untuk data yang masih dari data contoh (kategori).
  static const _jedaJaringan = Duration(milliseconds: 400);

  /// Lupakan data yang sudah diingat, supaya permintaan berikutnya
  /// mengambil data baru dari server (dipakai tombol "Coba Lagi").
  static void muatUlang() => sumber.lupakan();

  /// Semua wisata.
  Future<List<Wisata>> ambilSemua() => sumber.ambilSemua();

  /// Wisata yang ditandai populer.
  Future<List<Wisata>> ambilPopuler() async {
    final semua = await sumber.ambilSemua();
    return semua.where((w) => w.populer).toList();
  }

  /// Wisata yang paling baru ditambahkan (untuk bagian "Wisata Terbaru").
  Future<List<Wisata>> ambilTerbaru({int jumlah = 5}) async {
    final daftar = List.of(await sumber.ambilSemua())
      ..sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada));
    return daftar.take(jumlah).toList();
  }

  /// Beberapa wisata unggulan (rating tertinggi) untuk banner Beranda
  /// yang bisa digeser.
  Future<List<Wisata>> ambilSorotan({int jumlah = 3}) async {
    final daftar = List.of(await sumber.ambilSemua())
      ..sort((a, b) => b.rating.compareTo(a.rating));
    return daftar.take(jumlah).toList();
  }

  /// Mencari wisata sesuai [filter]: kata kunci, kategori, subkategori,
  /// label, lokasi, lalu diurutkan.
  ///
  /// Kata kunci dicocokkan (tanpa membedakan huruf besar/kecil) dengan:
  /// nama wisata, lokasi, alamat, label, serta nama kategori/subkategori.
  /// Jadi mengetik "gunung" juga menemukan wisata bersubkategori Gunung.
  Future<List<Wisata>> cari([
    FilterWisata filter = const FilterWisata(),
  ]) async {
    final semua = await sumber.ambilSemua();

    final namaKategori = {for (final k in DataContoh.kategori) k.id: k.nama};
    final kunci = filter.kataKunci.trim().toLowerCase();
    bool mengandung(String teks) => teks.toLowerCase().contains(kunci);

    final hasil = semua.where((w) {
      if (filter.kategoriId != null && w.kategoriId != filter.kategoriId) {
        return false;
      }
      if (filter.subkategoriId != null &&
          w.subkategoriId != filter.subkategoriId) {
        return false;
      }
      if (filter.lokasi != null && w.lokasi != filter.lokasi) return false;
      if (filter.label != null &&
          !w.label.any((l) => l.toLowerCase() == filter.label!.toLowerCase())) {
        return false;
      }
      if (kunci.isEmpty) return true;
      // Kategori, subkategori & label dicocokkan BESERTA padanan English
      // dan sinonimnya (data/istilah_pencarian.dart), jadi "beach" juga
      // menemukan wisata Pantai, apa pun bahasa aplikasi yang dipilih.
      final istilah = <String>[
        for (final nama in [
          ?namaKategori[w.kategoriId],
          ?namaKategori[w.subkategoriId],
          ...w.label,
        ])
          ...istilahUntuk(nama),
      ];
      return mengandung(w.nama) ||
          mengandung(w.lokasi) ||
          mengandung(w.alamat) ||
          istilah.any(mengandung);
    }).toList();

    switch (filter.urutan) {
      case UrutanWisata.populer:
        hasil.sort((a, b) => b.jumlahUlasan.compareTo(a.jumlahUlasan));
      case UrutanWisata.ratingTertinggi:
        hasil.sort((a, b) => b.rating.compareTo(a.rating));
      case UrutanWisata.hargaTerendah:
        hasil.sort((a, b) => a.hargaMulai.compareTo(b.hargaMulai));
      case UrutanWisata.hargaTertinggi:
        hasil.sort((a, b) => b.hargaMulai.compareTo(a.hargaMulai));
    }
    return hasil;
  }

  /// Daftar lokasi (provinsi) yang punya wisata, untuk filter lokasi.
  Future<List<String>> ambilDaftarLokasi() async {
    final semua = await sumber.ambilSemua();
    return semua.map((w) => w.lokasi).toSet().toList()..sort();
  }

  /// Satu wisata berdasarkan id. Hasilnya null kalau tidak ditemukan
  /// (termasuk destinasi yang berstatus Draf/Nonaktif di admin).
  Future<Wisata?> ambilDetail(int id) async {
    for (final w in await sumber.ambilSemua()) {
      if (w.id == id) return w;
    }
    return null;
  }

  /// Paket lengkap untuk halaman Detail Wisata: wisata + galeri +
  /// fasilitas + aktivitas + kuliner sekitar + jenis tiket + ulasan.
  /// Hasilnya null kalau wisata tidak ditemukan.
  Future<DetailWisata?> ambilDetailLengkap(int id) async {
    final wisata = await ambilDetail(id);
    if (wisata == null) return null;

    // Data pelengkap masih dari data contoh -> cari pasangannya lewat nama.
    // TODO: ganti dengan API Laravel (Langkah 2: ulasan, aktivitas, kuliner).
    final idLokal = cocokkanWisataLokal(wisata.nama)?.id;
    bool milik(int wisataId) => idLokal != null && wisataId == idLokal;

    final kategori = {for (final k in DataContoh.kategori) k.id: k};
    final sub = kategori[wisata.subkategoriId];
    return DetailWisata(
      wisata: wisata,
      namaKategori: sub?.nama ?? kategori[wisata.kategoriId]?.nama ?? 'Wisata',
      galeri: DataContohDetail.fotoWisata
          .where((f) => milik(f.wisataId))
          .toList(),
      fasilitas: DataContohDetail.fasilitas
          .where((f) => milik(f.wisataId))
          .toList(),
      aktivitas: DataContohDetail.aktivitas
          .where((a) => milik(a.wisataId))
          .toList(),
      kuliner: DataContohDetail.kuliner.where((k) => milik(k.wisataId)).toList()
        ..sort((a, b) => a.jarakKm.compareTo(b.jarakKm)),
      tiket: DataContohDetail.tiket.where((t) => milik(t.wisataId)).toList(),
      ulasan: DataContohDetail.ulasan.where((u) => milik(u.wisataId)).toList()
        ..sort((a, b) => b.tanggal.compareTo(a.tanggal)),
    );
  }

  /// Semua kategori, termasuk subkategori (untuk menampilkan nama kategori
  /// di kartu wisata).
  Future<List<Kategori>> ambilSemuaKategori() async {
    // TODO: ganti dengan API Laravel (belum ada tabel kategori)
    await Future.delayed(_jedaJaringan);
    return List.of(DataContoh.kategori);
  }

  /// Kategori utama (Alam, Pantai, Kuliner).
  Future<List<Kategori>> ambilKategoriUtama() async {
    // TODO: ganti dengan API Laravel (belum ada tabel kategori)
    await Future.delayed(_jedaJaringan);
    return DataContoh.kategori.where((k) => !k.adalahSubkategori).toList();
  }

  /// Subkategori dari satu kategori (misal subkategori Alam).
  Future<List<Kategori>> ambilSubkategori(int kategoriId) async {
    // TODO: ganti dengan API Laravel (belum ada tabel kategori)
    await Future.delayed(_jedaJaringan);
    return DataContoh.kategori.where((k) => k.parentId == kategoriId).toList();
  }

  /// Tombol kategori di Beranda: Alam, Pantai, Gunung, Kuliner, Budaya,
  /// Air Terjun. Setiap tombol membawa saringan untuk halaman Jelajah.
  Future<List<PintasanKategori>> ambilPintasanKategori() async {
    // TODO: ganti dengan API Laravel (belum ada tabel kategori)
    await Future.delayed(_jedaJaringan);
    Kategori? cariSlug(String slug) {
      for (final k in DataContoh.kategori) {
        if (k.slug == slug) return k;
      }
      return null;
    }

    PintasanKategori? dariKategori(String slug, String ikon) {
      final k = cariSlug(slug);
      if (k == null) return null;
      return PintasanKategori(
        nama: k.nama,
        ikon: ikon,
        filter: k.adalahSubkategori
            ? FilterWisata(kategoriId: k.parentId, subkategoriId: k.id)
            : FilterWisata(kategoriId: k.id),
      );
    }

    return [
      dariKategori('alam', 'alam'),
      dariKategori('pantai', 'pantai'),
      dariKategori('gunung', 'gunung'),
      dariKategori('kuliner', 'kuliner'),
      // "Budaya" belum menjadi kategori di database, jadi memakai label.
      const PintasanKategori(
        nama: 'Budaya',
        ikon: 'budaya',
        filter: FilterWisata(label: 'Budaya'),
      ),
      dariKategori('air-terjun', 'air_terjun'),
    ].whereType<PintasanKategori>().toList();
  }
}
