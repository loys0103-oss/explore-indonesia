import 'detail_pemesanan.dart';
import 'json_bantu.dart';
import 'status.dart';

/// Bentuk data tabel `pemesanan` (satu transaksi pemesanan tiket).
///
/// Perumpamaan: ini "nota" pesanan. Isi barang-barangnya (berapa tiket
/// Dewasa, berapa tiket Anak) ada di [detail] (tabel `detail_pemesanan`).
class Pemesanan {
  final int id;
  final String kodeBooking; // misal "EXP-2025-0517"
  final int userId;
  final int wisataId;
  final String namaWisata; // disalin supaya mudah ditampilkan
  final String fotoWisata;
  final DateTime tanggalKunjungan;
  final String namaPemesan;
  final String emailPemesan;
  final String teleponPemesan;
  final int totalHarga; // subtotal tiket + biaya layanan
  final int biayaLayanan; // biaya tambahan (0 = gratis)
  final StatusPemesanan status;
  final DateTime dibuatPada;
  final List<DetailPemesanan> detail;

  /// Terisi hanya kalau pesanan dibatalkan (riwayat tidak dihapus).
  final DateTime? dibatalkanPada;
  final String? alasanBatal;

  const Pemesanan({
    required this.id,
    required this.kodeBooking,
    required this.userId,
    required this.wisataId,
    required this.namaWisata,
    required this.fotoWisata,
    required this.tanggalKunjungan,
    required this.namaPemesan,
    required this.emailPemesan,
    required this.teleponPemesan,
    required this.totalHarga,
    this.biayaLayanan = 0,
    required this.status,
    required this.dibuatPada,
    this.detail = const [],
    this.dibatalkanPada,
    this.alasanBatal,
  });

  /// Total semua tiket, misal 2 Dewasa + 1 Anak = 3.
  int get jumlahTiket => detail.fold(0, (total, d) => total + d.jumlah);

  /// Jumlah harga tiket saja (tanpa biaya layanan).
  int get subtotalTiket => detail.fold(0, (total, d) => total + d.subtotal);

  /// Ringkasan tiket, misal "2 Dewasa, 1 Anak-anak".
  String get ringkasanTiket => detail
      .where((d) => d.jumlah > 0)
      .map((d) => '${d.jumlah} ${d.jenisTiket}')
      .join(', ');

  /// Salinan dengan status baru (data lain tidak berubah).
  /// [dibatalkanPada] & [alasanBatal] diisi saat pesanan dibatalkan.
  Pemesanan copyWith({
    StatusPemesanan? status,
    DateTime? dibatalkanPada,
    String? alasanBatal,
  }) => Pemesanan(
    id: id,
    kodeBooking: kodeBooking,
    userId: userId,
    wisataId: wisataId,
    namaWisata: namaWisata,
    fotoWisata: fotoWisata,
    tanggalKunjungan: tanggalKunjungan,
    namaPemesan: namaPemesan,
    emailPemesan: emailPemesan,
    teleponPemesan: teleponPemesan,
    totalHarga: totalHarga,
    biayaLayanan: biayaLayanan,
    status: status ?? this.status,
    dibuatPada: dibuatPada,
    detail: detail,
    dibatalkanPada: dibatalkanPada ?? this.dibatalkanPada,
    alasanBatal: alasanBatal ?? this.alasanBatal,
  );

  factory Pemesanan.fromJson(Map<String, dynamic> json) => Pemesanan(
    id: keInt(json['id']),
    kodeBooking: json['kode_booking'] ?? '',
    userId: keInt(json['user_id']),
    wisataId: keInt(json['wisata_id']),
    namaWisata: json['nama_wisata'] ?? '',
    fotoWisata: json['foto_wisata'] ?? '',
    tanggalKunjungan: keTanggal(json['tanggal_kunjungan']),
    namaPemesan: json['nama_pemesan'] ?? '',
    emailPemesan: json['email_pemesan'] ?? '',
    teleponPemesan: json['telepon_pemesan'] ?? '',
    totalHarga: keInt(json['total_harga']),
    biayaLayanan: keInt(json['biaya_layanan']),
    status: StatusPemesanan.dariKode(json['status']),
    dibuatPada: keTanggal(json['created_at']),
    detail: (json['detail'] as List? ?? const [])
        .map((d) => DetailPemesanan.fromJson(d as Map<String, dynamic>))
        .toList(),
    dibatalkanPada: keTanggalAtauNull(json['dibatalkan_pada']),
    alasanBatal: json['alasan_batal'],
  );

  /// SEMUA kolom, untuk disimpan di penyimpanan lokal (BUKAN untuk API).
  /// Nama kolom sama dengan yang dibaca [Pemesanan.fromJson].
  Map<String, dynamic> keJsonLokal() => {
    'id': id,
    'kode_booking': kodeBooking,
    'user_id': userId,
    'wisata_id': wisataId,
    'nama_wisata': namaWisata,
    'foto_wisata': fotoWisata,
    'tanggal_kunjungan': tanggalKunjungan.toIso8601String(),
    'nama_pemesan': namaPemesan,
    'email_pemesan': emailPemesan,
    'telepon_pemesan': teleponPemesan,
    'total_harga': totalHarga,
    'biaya_layanan': biayaLayanan,
    'status': status.kode,
    'created_at': dibuatPada.toIso8601String(),
    'detail': detail.map((d) => d.keJsonLokal()).toList(),
    'dibatalkan_pada': dibatalkanPada?.toIso8601String(),
    'alasan_batal': alasanBatal,
  };

  /// Data yang dikirim ke API Laravel saat membuat pesanan baru.
  /// (Total harga TIDAK dikirim; server yang menghitung ulang supaya aman.)
  Map<String, dynamic> toJson() => {
    'wisata_id': wisataId,
    'tanggal_kunjungan': tanggalKunjungan.toIso8601String().split('T').first,
    'nama_pemesan': namaPemesan,
    'email_pemesan': emailPemesan,
    'telepon_pemesan': teleponPemesan,
    'detail': detail.map((d) => d.toJson()).toList(),
  };
}
