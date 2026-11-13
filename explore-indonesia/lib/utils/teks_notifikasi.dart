import 'package:intl/intl.dart';

import '../models/notifikasi.dart';
import 'bahasa.dart';
import 'format.dart';

/// Teks notifikasi dibuat dari KODE JENIS + DATA, bukan disimpan sebagai
/// kalimat jadi. Jadi notifikasi (termasuk yang lama) selalu tampil dalam
/// bahasa yang sedang dipilih.
///
/// Kode yang dikenal (data yang dibutuhkan di dalam kurung):
/// - sambutan
/// - pesanan_dibuat      (kode, wisata, tanggal, jumlah)
/// - menunggu_online     (kode, total, metode, batas)
/// - menunggu_lokasi     (kode, wisata)
/// - bayar_berhasil      (kode, wisata, tanggal)
/// - bayar_gagal         (kode)
/// - pengingat_besok     (kode, wisata)
/// - pengingat_hari_ini  (kode, wisata)
/// - batal_lunas         (kode)
/// - batal_belum_bayar   (kode)
class TeksNotif {
  const TeksNotif(this.judul, this.isi);
  final String judul;
  final String isi;
}

/// Susun teks untuk [kode] + [data] dalam bahasa tertentu.
/// Hasil null = kode tidak dikenal.
TeksNotif? teksTemplat(
  String kode,
  Map<String, String> data, {
  required bool inggris,
}) {
  String d(String k) => data[k] ?? '';
  final loc = inggris ? 'en_US' : 'id_ID';
  String tgl(String k) {
    final t = DateTime.tryParse(d(k));
    return t == null ? d(k) : Format.tanggalPendek(t, locale: loc);
  }

  String tglJam(String k) {
    final t = DateTime.tryParse(d(k));
    return t == null ? d(k) : Format.tanggalJam(t, locale: loc);
  }

  String total() {
    final n = int.tryParse(d('total'));
    return n == null ? d('total') : Format.rupiah(n);
  }

  TeksNotif p(String jId, String iId, String jEn, String iEn) =>
      inggris ? TeksNotif(jEn, iEn) : TeksNotif(jId, iId);

  return switch (kode) {
    'sambutan' => p(
      'Selamat datang di Explore Indonesia',
      'Status pesanan dan pembayaranmu akan muncul di sini. Notifikasi ini '
          'dibuat oleh aplikasi (lokal), belum dikirim dari server.',
      'Welcome to Explore Indonesia',
      'Your booking and payment updates will appear here. This notification '
          'is created by the app (local), not sent by a server.',
    ),
    'pesanan_dibuat' => p(
      'Pesanan ${d('kode')} dibuat',
      '${d('wisata')}, ${tgl('tanggal')} (${d('jumlah')} tiket). Selesaikan '
          'pembayaran agar e-tiket terbit.',
      'Booking ${d('kode')} created',
      '${d('wisata')}, ${tgl('tanggal')} (${d('jumlah')} tickets). Complete '
          'the payment so your e-ticket can be issued.',
    ),
    'menunggu_online' => p(
      'Menunggu pembayaran ${d('kode')}',
      'Selesaikan pembayaran ${total()} lewat ${d('metode')} sebelum '
          '${tglJam('batas')}.',
      'Awaiting payment for ${d('kode')}',
      'Pay ${total()} via ${d('metode')} before ${tglJam('batas')}.',
    ),
    'menunggu_lokasi' => p(
      'Menunggu pembayaran ${d('kode')}',
      'Bayar di loket ${d('wisata')} pada tanggal kunjungan. Tiket belum '
          'lunas sampai petugas mengonfirmasi.',
      'Awaiting payment for ${d('kode')}',
      'Pay at the ${d('wisata')} ticket counter on your visit date. The '
          'ticket is unpaid until staff confirm it.',
    ),
    'bayar_berhasil' => p(
      'Pembayaran berhasil! E-tiket ${d('wisata')} terbit',
      'Pesanan ${d('kode')} lunas (simulasi). Tunjukkan e-tiket saat '
          'berkunjung pada ${tgl('tanggal')}.',
      'Payment successful! E-ticket for ${d('wisata')} issued',
      'Booking ${d('kode')} is paid (simulation). Show the e-ticket on your '
          'visit on ${tgl('tanggal')}.',
    ),
    'bayar_gagal' => p(
      'Pembayaran ${d('kode')} gagal',
      'Pesanan masih menunggu pembayaran. Coba bayar lagi atau ganti metode '
          'pembayaran.',
      'Payment for ${d('kode')} failed',
      'The booking is still awaiting payment. Try again or choose another '
          'payment method.',
    ),
    'pengingat_besok' => p(
      'Besok berkunjung ke ${d('wisata')}',
      'Siapkan e-tiket ${d('kode')} dan datang sesuai jam operasional. Jaga '
          'kebersihan destinasi, ya!',
      'Tomorrow: visit to ${d('wisata')}',
      'Have e-ticket ${d('kode')} ready and arrive during opening hours. '
          'Please keep the destination clean!',
    ),
    'pengingat_hari_ini' => p(
      'Hari ini kunjungan ke ${d('wisata')}',
      'Siapkan e-tiket ${d('kode')} dan datang sesuai jam operasional. Jaga '
          'kebersihan destinasi, ya!',
      'Today: visit to ${d('wisata')}',
      'Have e-ticket ${d('kode')} ready and arrive during opening hours. '
          'Please keep the destination clean!',
    ),
    'batal_lunas' => p(
      'Pesanan ${d('kode')} dibatalkan',
      'E-tiket tidak berlaku lagi. Pengembalian dana belum otomatis; lihat '
          'status refund di Detail Pesanan atau hubungi Pusat Bantuan.',
      'Booking ${d('kode')} cancelled',
      'The e-ticket is no longer valid. Refunds are not automatic yet; see '
          'the refund status in Booking Details or contact the Help Center.',
    ),
    'batal_belum_bayar' => p(
      'Pesanan ${d('kode')} dibatalkan',
      'Pesanan dibatalkan sebelum dibayar. Tidak ada dana yang ditarik.',
      'Booking ${d('kode')} cancelled',
      'Cancelled before payment. No money was charged.',
    ),
    _ => null,
  };
}

/// Teks yang DITAMPILKAN untuk notifikasi [n] sesuai bahasa aktif.
/// Urutan: templat dari kode -> versi English tersimpan -> teks asli.
TeksNotif teksNotifikasi(Notifikasi n) {
  final kode = n.kode;
  if (kode != null) {
    final t = teksTemplat(kode, n.data, inggris: bahasaInggris);
    if (t != null) return t;
  }
  return TeksNotif(
    tr(n.judul, n.judulEn ?? n.judul),
    tr(n.isi, n.isiEn ?? n.isi),
  );
}

// ------------------------------------------------------------- migrasi
/// Kenali notifikasi LAMA (hanya punya kalimat Indonesia) lalu tentukan
/// kode + datanya, supaya bisa tampil dalam bahasa apa pun.
/// Kalimat lama berasal dari templat aplikasi ini sendiri, jadi polanya
/// pasti. Kalau tidak cocok, kembalikan null (notifikasi dibiarkan).
(String, Map<String, String>)? kenaliNotifikasiLama(Notifikasi n) {
  final j = n.judul, i = n.isi;
  final kodeBooking = RegExp(r'EXP-\d+-\d+').firstMatch('$j $i')?.group(0);
  DateTime? tanggalId(String s, String pola) {
    try {
      return DateFormat(pola, 'id_ID').parseStrict(s.trim());
    } catch (_) {
      return null;
    }
  }

  if (n.kunci == 'sambutan') return ('sambutan', {});

  var m = RegExp(r'^(Besok berkunjung ke|Hari ini kunjungan ke) (.+)$')
      .firstMatch(j);
  if (m != null && kodeBooking != null) {
    return (
      m.group(1)!.startsWith('Besok')
          ? 'pengingat_besok'
          : 'pengingat_hari_ini',
      {'kode': kodeBooking, 'wisata': m.group(2)!},
    );
  }
  m = RegExp(r'^Pesanan (\S+) dibuat$').firstMatch(j);
  if (m != null) {
    final r = RegExp(r'^(.+), (\d{1,2} \S+ \d{4}) \((\d+) tiket\)')
        .firstMatch(i);
    final t = r == null ? null : tanggalId(r.group(2)!, 'd MMM yyyy');
    if (r == null || t == null) return null;
    return (
      'pesanan_dibuat',
      {
        'kode': m.group(1)!,
        'wisata': r.group(1)!,
        'tanggal': t.toIso8601String(),
        'jumlah': r.group(3)!,
      },
    );
  }
  m = RegExp(r'^Pesanan (\S+) dibatalkan$').firstMatch(j);
  if (m != null) {
    return (
      i.startsWith('E-tiket tidak berlaku')
          ? 'batal_lunas'
          : 'batal_belum_bayar',
      {'kode': m.group(1)!},
    );
  }
  m = RegExp(r'^Menunggu pembayaran (\S+)$').firstMatch(j);
  if (m != null) {
    final lokasi = RegExp(r'^Bayar di loket (.+) pada tanggal kunjungan')
        .firstMatch(i);
    if (lokasi != null) {
      return (
        'menunggu_lokasi',
        {'kode': m.group(1)!, 'wisata': lokasi.group(1)!},
      );
    }
    final online = RegExp(
      r'^Selesaikan pembayaran Rp ([\d.]+) lewat (.+) sebelum (.+)\.$',
    ).firstMatch(i);
    final batas = online == null
        ? null
        : tanggalId(online.group(3)!, 'd MMM yyyy, HH.mm');
    if (online == null || batas == null) return null;
    return (
      'menunggu_online',
      {
        'kode': m.group(1)!,
        'total': online.group(1)!.replaceAll('.', ''),
        'metode': online.group(2)!,
        'batas': batas.toIso8601String(),
      },
    );
  }
  m = RegExp(r'^Pembayaran berhasil! E-tiket (.+) terbit$').firstMatch(j);
  if (m != null) {
    final r = RegExp(r'pada (.+)\.$').firstMatch(i);
    final t = r == null ? null : tanggalId(r.group(1)!, 'd MMM yyyy');
    if (kodeBooking == null || t == null) return null;
    return (
      'bayar_berhasil',
      {
        'kode': kodeBooking,
        'wisata': m.group(1)!,
        'tanggal': t.toIso8601String(),
      },
    );
  }
  m = RegExp(r'^Pembayaran (\S+) gagal$').firstMatch(j);
  if (m != null) return ('bayar_gagal', {'kode': m.group(1)!});
  return null;
}
