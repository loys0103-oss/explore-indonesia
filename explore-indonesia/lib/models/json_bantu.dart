/// Fungsi kecil untuk membaca data JSON dari API Laravel dengan aman.
///
/// Kenapa perlu? Laravel kadang mengirim angka sebagai teks, misalnya
/// harga "350000.00" (teks), bukan 350000 (angka). Fungsi di bawah ini
/// mengubahnya ke bentuk yang benar supaya aplikasi tidak error.
library;

int keInt(dynamic nilai, [int cadangan = 0]) {
  if (nilai is int) return nilai;
  if (nilai is num) return nilai.toInt();
  if (nilai is String) return double.tryParse(nilai)?.toInt() ?? cadangan;
  return cadangan;
}

double keDouble(dynamic nilai, [double cadangan = 0]) {
  if (nilai is num) return nilai.toDouble();
  if (nilai is String) return double.tryParse(nilai) ?? cadangan;
  return cadangan;
}

DateTime keTanggal(dynamic nilai) {
  if (nilai is String) return DateTime.tryParse(nilai) ?? DateTime.now();
  return DateTime.now();
}

DateTime? keTanggalAtauNull(dynamic nilai) {
  if (nilai is String) return DateTime.tryParse(nilai);
  return null;
}
