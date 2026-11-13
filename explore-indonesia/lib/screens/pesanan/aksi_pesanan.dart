import 'package:flutter/material.dart';

import '../../data/pemesanan_repository.dart';
import '../../models/pemesanan.dart';
import '../../models/status.dart';
import '../../rute.dart';

/// Aksi yang dipakai bersama oleh kartu pesanan dan halaman Detail Pesanan,
/// supaya tombol yang sama selalu membuka halaman yang sama.

/// "Bayar Sekarang": belum ada pembayaran / pembayaran lama gagal ->
/// Pilih Metode; pembayaran masih menunggu -> instruksi bayar.
void bukaPembayaran(BuildContext context, Pemesanan p) {
  final bayar = PemesananRepository.instance.pembayaranTerakhir(p.id);
  final masihMenunggu = bayar?.status == StatusPembayaran.menunggu;
  Navigator.pushNamed(
    context,
    masihMenunggu ? Rute.statusBayar : Rute.metodeBayar,
    arguments: p.id,
  );
}

void bukaETiket(BuildContext context, Pemesanan p) =>
    Navigator.pushNamed(context, Rute.eTiket, arguments: p.id);

void bukaDetailPesanan(BuildContext context, Pemesanan p) =>
    Navigator.pushNamed(context, Rute.detailPesanan, arguments: p.id);

/// "Pesan Lagi": buka halaman Detail Wisata yang sama.
void pesanLagi(BuildContext context, Pemesanan p) =>
    Navigator.pushNamed(context, Rute.detail, arguments: p.wisataId);

/// Aksi utama kartu sesuai status pesanan.
void aksiUtamaPesanan(BuildContext context, Pemesanan p) {
  switch (p.status) {
    case StatusPemesanan.menungguPembayaran:
      bukaPembayaran(context, p);
    case StatusPemesanan.aktif:
      bukaETiket(context, p);
    case StatusPemesanan.selesai ||
        StatusPemesanan.dibatalkan ||
        StatusPemesanan.gagal:
      pesanLagi(context, p);
  }
}
