import '../models/metode_pembayaran.dart';
import 'api_client.dart';
import 'data_contoh_detail.dart';

/// "Sumber" daftar metode pembayaran untuk [PemesananRepository].
/// - [SumberMetodeApi]   -> GET /api/pembayaran (dipakai aplikasi)
/// - [SumberMetodeLokal] -> data contoh (dipakai tes, tanpa server)
abstract class SumberMetodePembayaran {
  Future<List<MetodePembayaran>> ambilSemua();
}

/// Mengambil metode dari tabel `pembayaran` di admin
/// (nama, jenis, biaya, aktif). Hanya yang **aktif** (saklar menyala) tampil.
class SumberMetodeApi extends SumberMetodePembayaran {
  @override
  Future<List<MetodePembayaran>> ambilSemua() async {
    final json = await ApiClient.ambil('/pembayaran');
    if (json is! List) {
      throw ApiException('Format data pembayaran dari server tidak dikenal.');
    }
    return [
      for (final baris in json.whereType<Map<String, dynamic>>())
        if (baris['aktif'] == true) ?metodeDariApi(baris),
    ];
  }
}

class SumberMetodeLokal extends SumberMetodePembayaran {
  @override
  Future<List<MetodePembayaran>> ambilSemua() async {
    // Jeda pura-pura (sama dengan sebelumnya di PemesananRepository).
    await Future.delayed(const Duration(milliseconds: 600));
    return List.of(DataContohDetail.metodePembayaran);
  }
}

/// Jenis di admin -> kelompok di aplikasi. "Kartu Kredit" belum punya
/// layar pembayaran di aplikasi, jadi belum ditampilkan.
const _kelompokDariJenis = {
  'Virtual Account': KelompokMetode.virtualAccount,
  'QR Code': KelompokMetode.instan,
  'E-Wallet': KelompokMetode.eWallet,
};

/// Nama di admin yang berbeda dengan nama di data contoh (huruf kecil).
const _namaLain = {'bri virtual account (briva)': 'bri virtual account'};

/// Menerjemahkan satu baris tabel `pembayaran` menjadi [MetodePembayaran].
/// Hasilnya null kalau jenisnya belum didukung aplikasi.
///
/// Tabel di admin belum punya kode, singkatan (tulisan di kotak logo),
/// keterangan, dan awalan nomor VA simulasi. Semua itu diambil dari data
/// contoh yang NAMANYA cocok; kalau tidak ada yang cocok, dibuat otomatis.
MetodePembayaran? metodeDariApi(Map<String, dynamic> json) {
  final kelompok = _kelompokDariJenis[json['jenis']];
  if (kelompok == null) return null;

  final nama = (json['nama'] as String? ?? '').trim();
  final id = json['id'];
  final kunci = nama.toLowerCase();
  final dicari = _namaLain[kunci] ?? kunci;
  MetodePembayaran? cocok;
  for (final m in DataContohDetail.metodePembayaran) {
    if (m.nama.toLowerCase() == dicari) cocok = m;
  }

  final adalahVa = kelompok == KelompokMetode.virtualAccount;
  return MetodePembayaran(
    kode: cocok?.kode ?? 'metode_$id', // disimpan di data pembayaran pesanan
    nama: nama,
    singkatan: cocok?.singkatan ?? _singkatan(nama),
    keterangan: cocok?.keterangan ?? '',
    kelompok: kelompok,
    // Nomor VA SIMULASI butuh awalan; metode VA baru diberi awalan dari id.
    prefiksVa: adalahVa
        ? (cocok?.prefiksVa ?? '8${'$id'.padLeft(3, '0')}')
        : null,
    namaEn: cocok?.namaEn,
    keteranganEn: cocok?.keteranganEn,
    idServer: id is num ? id.toInt() : null,
    biaya: (json['biaya'] as num?)?.toInt() ?? 0,
  );
}

/// Tulisan pendek untuk kotak logo, mis. "ShopeePay & OVO" -> "ShopeePay".
String _singkatan(String nama) {
  final kata = nama.split(RegExp(r'[\s&/(]+')).where((k) => k.isNotEmpty);
  return kata.isEmpty ? '?' : kata.first;
}
