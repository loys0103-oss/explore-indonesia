import 'package:flutter/material.dart';

import '../../../data/liburan_bersama_repository.dart';
import '../../../models/liburan_bersama.dart';
import '../../../utils/bahasa.dart';
import '../../../utils/format.dart';

/// Pesan undangan yang disalin lalu dikirim lewat aplikasi chat.
/// Berisi nama rencana, tanggal, KODE, dan cara bergabung. Tautan hanya
/// ikut kalau aplikasi sudah punya alamat publik (bukan localhost).
String teksUndangan(Rencana r) {
  final tanggal = r.tanggalMulai == null && r.tanggalSelesai == null
      ? ''
      : ' (${teksTanggalRencana(r.tanggalMulai, r.tanggalSelesai)})';
  final tautan = LiburanBersamaRepository.tautanUndangan(r.kodeUndangan);
  return tr(
    'UNDANGAN RENCANA LIBURAN BERSAMA\n\n'
        'Hai! Yuk ikut merencanakan "${r.nama}"$tanggal bareng di aplikasi Explore Indonesia. '
        'Kita pilih destinasinya lewat voting dan catat biaya bersama di sana.\n\n'
        'Kode undangan: ${r.kodeUndangan}\n\n'
        'Cara bergabung:\n'
        '1. Buka aplikasi Explore Indonesia dan masuk ke akunmu\n'
        '2. Pilih Profil > Rencana Liburan Bersama > Gabung\n'
        '3. Masukkan kode ${r.kodeUndangan}'
        '${tautan == null ? '' : '\n\nAtau langsung buka: $tautan'}',
    'GROUP TRIP PLAN INVITATION\n\n'
        'Hi! Join me in planning "${r.nama}"$tanggal on the Explore Indonesia app. '
        'We will vote on destinations and track shared costs there.\n\n'
        'Invite code: ${r.kodeUndangan}\n\n'
        'How to join:\n'
        '1. Open the Explore Indonesia app and log in\n'
        '2. Go to Profile > Group Trip Plans > Join\n'
        '3. Enter the code ${r.kodeUndangan}'
        '${tautan == null ? '' : '\n\nOr open directly: $tautan'}',
  );
}

/// Teks tanggal perjalanan untuk kartu & halaman rencana:
///   kosong            -> "Tanggal belum ditentukan"
///   hanya mulai       -> "20 Des 2026"
///   mulai & selesai   -> "20 Des 2026 – 23 Des 2026"
String teksTanggalRencana(DateTime? mulai, DateTime? selesai) {
  if (mulai == null && selesai == null) {
    return tr('Tanggal belum ditentukan', 'Dates not set yet');
  }
  if (mulai == null) return Format.tanggalPendek(selesai!);
  if (selesai == null || selesai == mulai) return Format.tanggalPendek(mulai);
  return '${Format.tanggalPendek(mulai)} – ${Format.tanggalPendek(selesai)}';
}

/// "3 anggota" / "3 members".
String teksJumlahAnggota(int n) => tr('$n anggota', n == 1 ? '1 member' : '$n members');

// ------------------------------------------------ kategori pengeluaran

/// Ikon untuk setiap kategori pengeluaran.
IconData ikonKategori(String kategori) => switch (kategori) {
  'Transportasi' => Icons.directions_bus_rounded,
  'Penginapan' => Icons.hotel_rounded,
  'Makan' => Icons.restaurant_rounded,
  'Tiket' => Icons.confirmation_number_outlined,
  _ => Icons.receipt_long_outlined,
};

/// Nama kategori sesuai bahasa aplikasi. Nilai yang dikirim ke server
/// tetap bahasa Indonesia (Transportasi, Penginapan, ...).
String labelKategori(String kategori) => switch (kategori) {
  'Transportasi' => tr('Transportasi', 'Transport'),
  'Penginapan' => tr('Penginapan', 'Lodging'),
  'Makan' => tr('Makan', 'Food'),
  'Tiket' => tr('Tiket', 'Tickets'),
  _ => tr('Lainnya', 'Other'),
};
