import '../models/rencana_perjalanan.dart';

/// "Asisten" yang menyarankan pembagian destinasi ke hari-hari perjalanan.
///
/// VERSI AWAL (aturan sederhana, tanpa peta/jarak):
///   1. Destinasi dengan LOKASI yang sama dikumpulkan berdekatan, supaya
///      sebisa mungkin dikunjungi di hari yang sama (hemat waktu jalan).
///   2. Jumlah destinasi dibagi RATA ke semua hari. Kalau tidak pas,
///      hari-hari awal mendapat satu destinasi lebih banyak.
///   3. Urutan yang sudah disusun pengguna tetap dihormati: kelompok lokasi
///      yang muncul lebih dulu di jadwal sekarang, tetap lebih dulu.
///
/// Perumpamaan: 6 destinasi, 3 hari, 4 di Yogyakarta + 2 di Magelang
///   -> Hari 1: Yogya, Yogya | Hari 2: Yogya, Yogya | Hari 3: Magelang x2.
///
/// Biaya dan catatan setiap kunjungan TIDAK diubah, hanya hari & urutannya.
class SaranJadwal {
  SaranJadwal._();

  /// Susun ulang kunjungan [rencana] menjadi jadwal yang disarankan.
  /// Hasilnya daftar kunjungan baru (hari sudah diisi), urut per hari.
  static List<KunjunganRencana> susun(RencanaPerjalanan rencana) {
    if (rencana.kunjungan.isEmpty) return const [];

    // 1. Urutan sekarang: hari 1 dulu, lalu hari 2, dst.
    final urutSekarang = <KunjunganRencana>[
      for (var h = 1; h <= rencana.jumlahHari; h++) ...rencana.kunjunganHari(h),
    ];
    // Jaga-jaga ada kunjungan dengan hari di luar batas.
    for (final k in rencana.kunjungan) {
      if (!urutSekarang.contains(k)) urutSekarang.add(k);
    }

    // 2. Kumpulkan per lokasi (huruf besar/kecil dan spasi diabaikan).
    //    Kunjungan tanpa lokasi berdiri sendiri.
    final perLokasi = <String, List<KunjunganRencana>>{};
    for (final k in urutSekarang) {
      final lokasi = k.lokasi.trim().toLowerCase();
      final kunci = lokasi.isEmpty ? '#tanpa-lokasi-${k.id}' : lokasi;
      perLokasi.putIfAbsent(kunci, () => []).add(k);
    }
    final berderet = [for (final g in perLokasi.values) ...g];

    // 3. Bagi rata ke semua hari.
    final jumlahHari = rencana.jumlahHari;
    final dasar = berderet.length ~/ jumlahHari;
    final lebih = berderet.length % jumlahHari;
    final hasil = <KunjunganRencana>[];
    var i = 0;
    for (var h = 1; h <= jumlahHari; h++) {
      final jatah = dasar + (h <= lebih ? 1 : 0);
      for (var n = 0; n < jatah; n++) {
        hasil.add(berderet[i++].salinDengan(hari: h));
      }
    }
    return hasil;
  }

  /// Apakah saran sama persis dengan jadwal sekarang (tidak ada perubahan)?
  static bool samaDenganSekarang(
    RencanaPerjalanan rencana,
    List<KunjunganRencana> saran,
  ) {
    String jejak(List<KunjunganRencana> daftar) => [
      for (var h = 1; h <= rencana.jumlahHari; h++)
        [
          for (final k in daftar)
            if (k.hari == h) k.id,
        ].join(','),
    ].join('|');
    return jejak(rencana.kunjungan) == jejak(saran);
  }
}
