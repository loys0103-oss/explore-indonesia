/// Kata kunci alternatif untuk pencarian destinasi (Indonesia + English).
///
/// Pencarian TIDAK bergantung pada bahasa yang sedang tampil: "Pantai" bisa
/// ditemukan dengan "pantai", "beach", atau "coast", baik saat aplikasi
/// berbahasa Indonesia maupun English.
///
/// Hanya berisi padanan umum yang jelas maknanya, supaya pencarian tidak
/// memunculkan hasil yang tidak relevan.
/// TODO: ganti dengan API Laravel (pencarian & sinonim di server).
const Map<String, List<String>> istilahPencarian = {
  // kategori & subkategori
  'Alam': ['nature'],
  'Pantai': ['beach', 'coast'],
  'Kuliner': ['culinary', 'food'],
  'Budaya': ['culture', 'cultural'],
  'Gunung': ['mountain', 'volcano'],
  'Air Terjun': ['waterfall', 'falls'],
  'Danau': ['lake'],
  'Hutan': ['forest'],
  'Bukit': ['hill'],
  // label tema
  'Bahari': ['marine'],
  'Cagar Budaya': ['heritage'],
  'Petualangan': ['adventure'],
  'Keluarga': ['family'],
  'Taman Nasional': ['national park'],
};

/// Semua istilah untuk sebuah nama kategori/label: nama aslinya sendiri
/// ditambah padanan & sinonimnya.
List<String> istilahUntuk(String nama) => [nama, ...?istilahPencarian[nama]];
