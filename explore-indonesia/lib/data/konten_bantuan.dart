import 'pemesanan_repository.dart';
import '../utils/bahasa.dart';

/// Isi halaman Pusat Bantuan (design/Pusat Bantuan - Eksplore Indonesia.png).
///
/// Ini teks panduan milik aplikasi (seperti brosur). Aturan pembatalan
/// diambil dari [AturanPembatalan] supaya isi panduan selalu sama dengan
/// aturan yang benar-benar dipakai aplikasi.
class TanyaJawab {
  const TanyaJawab({
    required this.topik,
    required this.tanya,
    required this.jawab,
  });

  final String topik;
  final String tanya;
  final String jawab;
}

class PanduanLangkah {
  const PanduanLangkah({required this.judul, required this.langkah});
  final String judul;
  final List<String> langkah;
}

class KontenBantuan {
  KontenBantuan._();

  static const topik = [
    'Pemesanan',
    'Pembayaran',
    'E-Tiket',
    'Pembatalan',
    'Akun',
  ];

  /// TODO: ganti dengan kontak resmi (dari API Laravel / admin).
  /// Domain ".example" memang khusus untuk contoh dan tidak bisa menerima
  /// email, jadi tidak ada pesan yang terkirim ke orang lain.
  static const emailContoh = 'bantuan@explore-indonesia.example';

  static List<TanyaJawab> get pertanyaan => [
    TanyaJawab(
      topik: 'Pemesanan',
      tanya: tr(
        'Bagaimana cara memesan tiket wisata?',
        'How do I book an attraction ticket?',
      ),
      jawab: tr(
        'Buka destinasi > tekan "Pesan Tiket" > pilih tanggal kunjungan dan jumlah tiket > isi data pemesan > periksa di halaman Konfirmasi > tekan "Lanjutkan Pembayaran".',
        'Open a destination > tap "Book Ticket" > choose the visit date and number of tickets > fill in the booker details > check the Confirmation page > tap "Continue to Payment".',
      ),
    ),
    TanyaJawab(
      topik: 'Pemesanan',
      tanya: tr(
        'Di mana saya melihat pesanan saya?',
        'Where can I see my bookings?',
      ),
      jawab: tr(
        'Buka tab "Pesanan" di navigasi bawah. Tab "Aktif" berisi pesanan yang menunggu pembayaran dan e-tiket yang siap dipakai; tab "Riwayat" berisi pesanan selesai, dibatalkan, atau gagal.',
        'Open the "Bookings" tab in the bottom navigation. The "Active" tab lists bookings awaiting payment and e-tickets ready to use; the "History" tab lists completed, cancelled, or failed bookings.',
      ),
    ),
    TanyaJawab(
      topik: 'Pembayaran',
      tanya: tr(
        'Metode pembayaran apa saja yang tersedia?',
        'Which payment methods are available?',
      ),
      jawab: tr(
        'QRIS, Virtual Account (BCA, Mandiri, BRI, BNI), dompet digital (GoPay, OVO, DANA, ShopeePay), dan Bayar Langsung di Lokasi. Saat ini semua pembayaran masih MODE SIMULASI: tidak ada uang yang ditarik.',
        'QRIS, Virtual Account (BCA, Mandiri, BRI, BNI), e-wallets (GoPay, OVO, DANA, ShopeePay), and Pay at Location. All payments are currently in SIMULATION MODE: no money is charged.',
      ),
    ),
    TanyaJawab(
      topik: 'Pembayaran',
      tanya: tr(
        'Bagaimana jika saya memilih Bayar di Lokasi?',
        'What if I choose Pay at Location?',
      ),
      jawab: tr(
        'Status pesanan tetap "Menunggu Pembayaran" sampai petugas loket mengonfirmasi pembayaranmu. E-tiket terbit setelah dikonfirmasi.',
        'The booking stays "Awaiting Payment" until the counter staff confirm your payment. The e-ticket is issued after confirmation.',
      ),
    ),
    TanyaJawab(
      topik: 'Pembayaran',
      tanya: tr(
        'Pembayaran saya gagal atau kedaluwarsa, apa yang harus dilakukan?',
        'My payment failed or expired. What should I do?',
      ),
      jawab: tr(
        'Buka pesanan di tab Pesanan > "Bayar Sekarang", lalu pilih metode pembayaran lagi. Pesananmu tetap tersimpan.',
        'Open the booking in the Bookings tab > "Pay Now", then choose a payment method again. Your booking is still saved.',
      ),
    ),
    TanyaJawab(
      topik: 'E-Tiket',
      tanya: tr(
        'E-tiket tidak muncul setelah membayar?',
        'E-ticket not showing after paying?',
      ),
      jawab: tr(
        'E-tiket hanya terbit jika status pembayaran "Lunas". Buka tab Pesanan dan periksa statusnya. Jika masih "Menunggu Pembayaran", tekan "Cek Status Pembayaran" di halaman instruksi bayar.',
        'The e-ticket is issued only when the payment status is "Paid". Open the Bookings tab and check the status. If it is still "Awaiting Payment", tap "Check Payment Status" on the payment instructions page.',
      ),
    ),
    TanyaJawab(
      topik: 'E-Tiket',
      tanya: tr(
        'Apakah QR di e-tiket bisa dipindai petugas?',
        'Can staff scan the QR on the e-ticket?',
      ),
      jawab: tr(
        'Belum. QR di aplikasi ini adalah QR DEMO untuk tampilan saja dan tidak berlaku untuk masuk lokasi wisata.',
        'Not yet. The QR in this app is a DEMO QR for display only and is not valid for entry.',
      ),
    ),
    TanyaJawab(
      topik: 'Pembatalan',
      tanya: tr(
        'Bagaimana cara membatalkan pesanan?',
        'How do I cancel a booking?',
      ),
      jawab: tr(
        'Buka tab Pesanan > pilih pesanan > "Lihat Detail" > "Batalkan Pesanan", pilih alasan, lalu konfirmasi. Pesanan yang belum dibayar boleh dibatalkan kapan saja; pesanan lunas paling lambat H-${AturanPembatalan.batasHariSebelumKunjungan} sebelum tanggal kunjungan. Pesanan yang sudah selesai tidak dapat dibatalkan.',
        'Open the Bookings tab > choose a booking > "View Details" > "Cancel Booking", choose a reason, then confirm. Unpaid bookings can be cancelled anytime; paid bookings at the latest ${AturanPembatalan.batasHariSebelumKunjungan} day(s) before the visit date. Completed bookings cannot be cancelled.',
      ),
    ),
    TanyaJawab(
      topik: 'Pembatalan',
      tanya: tr(
        'Apakah dana saya otomatis kembali setelah membatalkan?',
        'Is my money refunded automatically after cancelling?',
      ),
      jawab: tr(
        'Belum. Sistem pengembalian dana (refund) belum tersedia. Untuk pesanan lunas yang dibatalkan, simpan kode booking dan hubungi layanan bantuan.',
        'Not yet. A refund system is not available yet. For cancelled paid bookings, keep the booking code and contact support.',
      ),
    ),
    TanyaJawab(
      topik: 'Akun',
      tanya: tr(
        'Bagaimana mengubah nama, nomor telepon, atau foto profil?',
        'How do I change my name, phone number, or profile photo?',
      ),
      jawab: tr(
        'Buka tab Profil > "Edit Profil". Email login belum bisa diubah karena perlu verifikasi dari server.',
        'Open the Profile tab > "Edit Profile". The login email cannot be changed yet because it requires server verification.',
      ),
    ),
    TanyaJawab(
      topik: 'Akun',
      tanya: tr(
        'Apakah riwayat pesanan hilang jika saya keluar akun?',
        'Is my booking history lost if I log out?',
      ),
      jawab: tr(
        'Tidak. Keluar akun hanya menghapus sesi login. Riwayat pesanan tetap tersimpan dan muncul lagi setelah kamu masuk kembali.',
        'No. Logging out only removes the login session. Your booking history is kept and appears again after you log back in.',
      ),
    ),
  ];

  static List<PanduanLangkah> get panduan => [
    PanduanLangkah(
      judul: tr('Panduan Pemesanan Tiket', 'Ticket Booking Guide'),
      langkah: [
        tr(
          'Cari destinasi di Beranda atau Jelajah.',
          'Find a destination on Home or Explore.',
        ),
        tr(
          'Buka detail wisata, lalu tekan "Pesan Tiket".',
          'Open the attraction details, then tap "Book Ticket".',
        ),
        tr(
          'Pilih tanggal kunjungan (tidak bisa tanggal lampau) dan jumlah tiket.',
          'Choose the visit date (past dates are not allowed) and the number of tickets.',
        ),
        tr(
          'Isi data pemesan, periksa ringkasan harga, lalu "Lanjutkan".',
          'Fill in the booker details, check the price summary, then tap "Continue".',
        ),
      ],
    ),
    PanduanLangkah(
      judul: tr('Panduan Pembayaran', 'Payment Guide'),
      langkah: [
        tr(
          'Pilih satu metode pembayaran, lalu "Konfirmasi Pembayaran".',
          'Choose one payment method, then tap "Confirm Payment".',
        ),
        tr(
          'Ikuti instruksi (nomor VA, QR, atau aplikasi e-wallet).',
          'Follow the instructions (VA number, QR, or e-wallet app).',
        ),
        tr(
          'Selesaikan sebelum batas waktu yang tertera.',
          'Complete it before the stated deadline.',
        ),
        tr(
          'Tekan "Cek Status Pembayaran" untuk melihat hasilnya.',
          'Tap "Check Payment Status" to see the result.',
        ),
      ],
    ),
    PanduanLangkah(
      judul: tr('Panduan E-Tiket', 'E-Ticket Guide'),
      langkah: [
        tr(
          'E-tiket terbit otomatis setelah pembayaran lunas.',
          'The e-ticket is issued automatically once paid.',
        ),
        tr(
          'Buka tab Pesanan > "Lihat E-Tiket".',
          'Open the Bookings tab > "View E-Ticket".',
        ),
        tr(
          'Salin kode booking untuk ditunjukkan saat berkunjung.',
          'Copy the booking code to show when you visit.',
        ),
      ],
    ),
    PanduanLangkah(
      judul: tr('Panduan Pembatalan', 'Cancellation Guide'),
      langkah: [
        tr(
          'Buka tab Pesanan > "Lihat Detail" pada pesanan.',
          'Open the Bookings tab > "View Details" on the booking.',
        ),
        tr(
          'Tekan "Batalkan Pesanan" (hanya muncul jika memenuhi aturan).',
          'Tap "Cancel Booking" (only shown if the rules allow it).',
        ),
        tr(
          'Pilih alasan, lalu konfirmasi pembatalan.',
          'Choose a reason, then confirm the cancellation.',
        ),
        tr(
          'Pesanan pindah ke tab Riwayat berstatus "Dibatalkan".',
          'The booking moves to the History tab with status "Cancelled".',
        ),
        tr(
          'Batas pembatalan pesanan lunas: H-${AturanPembatalan.batasHariSebelumKunjungan} sebelum kunjungan.',
          'Cancellation deadline for paid bookings: ${AturanPembatalan.batasHariSebelumKunjungan} day(s) before the visit.',
        ),
      ],
    ),
  ];
}
