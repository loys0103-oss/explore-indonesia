import '../utils/bahasa.dart';

/// Isi halaman Ketentuan & Privasi (Bahasa Indonesia + English).
///
/// PENTING: ini masih DRAF untuk keperluan pengembangan aplikasi dan
/// BELUM ditinjau oleh ahli hukum. Sebelum aplikasi dipakai publik,
/// isi ini (dan terjemahannya) harus diperiksa dan disetujui oleh pihak
/// yang berwenang.
class BagianLegal {
  const BagianLegal(this.judul, this.isi);
  final String judul;
  final String isi;
}

class KontenLegal {
  KontenLegal._();

  static String get versi => tr('Draf v1.0', 'Draft v1.0');
  static const diperbarui = '10 Nov 2026';

  static String get pengantar => tr(
    'Harap baca syarat dan ketentuan ini dengan saksama sebelum memesan '
        'tiket destinasi wisata melalui aplikasi Explore Indonesia.',
    'Please read these terms and conditions carefully before booking '
        'attraction tickets through the Explore Indonesia app.',
  );

  static String get catatanDraf => tr(
    'Dokumen ini masih draf untuk keperluan pengembangan aplikasi dan '
        'belum ditinjau oleh ahli hukum.',
    'This document is still a draft for app development and has not been '
        'reviewed by a legal expert.',
  );

  static List<BagianLegal> get syaratKetentuan => [
    BagianLegal(
      tr('Penggunaan Layanan', 'Use of the Service'),
      tr(
        'Explore Indonesia membantu kamu mencari informasi destinasi wisata, '
            'aktivitas, dan kuliner, serta memesan tiket masuk wisata. Pengguna '
            'wajib berusia minimal 17 tahun atau didampingi orang tua/wali, dan '
            'bertanggung jawab atas kebenaran data yang didaftarkan.',
        'Explore Indonesia helps you find information about destinations, '
            'activities, and food, and book attraction entry tickets. Users '
            'must be at least 17 years old or accompanied by a parent/guardian, '
            'and are responsible for the accuracy of the registered data.',
      ),
    ),
    BagianLegal(
      tr('Pemesanan & Pembayaran', 'Bookings & Payments'),
      tr(
        'Harga tiket ditampilkan dalam Rupiah (IDR). E-tiket hanya diterbitkan '
            'setelah pembayaran terverifikasi berhasil dalam batas waktu yang '
            'tertera. Selama aplikasi dalam tahap pengembangan, pembayaran '
            'berjalan dalam Mode Simulasi dan tidak memotong uang sungguhan.',
        'Ticket prices are charged in Rupiah (IDR). E-tickets are issued only '
            'after the payment is verified within the stated deadline. While '
            'the app is in development, payments run in Simulation Mode and no '
            'real money is charged.',
      ),
    ),
    BagianLegal(
      tr('Pembatalan & Pengembalian Dana', 'Cancellations & Refunds'),
      tr(
        'Pembatalan dan pengembalian dana mengikuti kebijakan pengelola '
            'masing-masing destinasi. Ketentuan yang berlaku ditampilkan pada '
            'rincian pesanan sebelum kamu melakukan pembayaran.',
        'Cancellations and refunds follow the policy of each destination '
            'operator. The applicable rules are shown in the booking details '
            'before you pay.',
      ),
    ),
    BagianLegal(
      tr('Ulasan & Konten Pengguna', 'Reviews & User Content'),
      tr(
        'Ulasan yang kamu tulis harus jujur, sopan, dan berdasarkan pengalaman '
            'sendiri. Ulasan yang mengandung SARA, ujaran kebencian, atau '
            'promosi dapat dihapus.',
        'Reviews must be honest, polite, and based on your own experience. '
            'Reviews containing discrimination, hate speech, or promotion may '
            'be removed.',
      ),
    ),
    BagianLegal(
      tr('Perubahan Ketentuan', 'Changes to the Terms'),
      tr(
        'Ketentuan ini dapat diperbarui sewaktu-waktu. Tanggal pembaruan '
            'terakhir selalu ditampilkan di bagian atas halaman ini.',
        'These terms may be updated at any time. The last updated date is '
            'always shown at the top of this page.',
      ),
    ),
  ];

  static List<BagianLegal> get kebijakanPrivasi => [
    BagianLegal(
      tr('Pengumpulan Data', 'Data Collection'),
      tr(
        'Kami mengumpulkan data yang kamu isi sendiri: nama lengkap, email, '
            'nomor telepon, foto profil (jika kamu memilihnya), serta riwayat '
            'pemesanan tiket dan ulasan.',
        'We collect the data you enter yourself: full name, email, phone '
            'number, profile photo (if you choose one), and your ticket '
            'booking history and reviews.',
      ),
    ),
    BagianLegal(
      tr('Penggunaan Data', 'Data Use'),
      tr(
        'Data dipakai untuk memproses pemesanan, mengirim e-tiket, menampilkan '
            'riwayat pesanan, dan menghubungi kamu bila ada perubahan jadwal.',
        'Data is used to process bookings, send e-tickets, show your booking '
            'history, and contact you about schedule changes.',
      ),
    ),
    BagianLegal(
      tr('Penyimpanan Data', 'Data Storage'),
      tr(
        'Selama aplikasi belum terhubung ke server, data disimpan di '
            'penyimpanan browser perangkatmu: akun yang didaftarkan di '
            'perangkat ini, riwayat pesanan, favorit, notifikasi, pilihan '
            'bahasa & mata uang, serta foto profil. Kata sandi TIDAK disimpan '
            'dalam bentuk asli; yang disimpan hanya hash (sidik jari) kata '
            'sandi. Penyimpanan browser dapat dibaca oleh orang yang memegang '
            'perangkatmu, jadi gunakan kata sandi yang kuat dan jangan dipakai '
            'di layanan lain. Jika kamu mencentang "Ingat saya", aplikasi juga '
            'menyimpan nama, email, dan nomor telepon agar tidak perlu login '
            'ulang. Menghapus data browser akan menghapus semua data ini.',
        'Until the app is connected to a server, data is stored in your '
            'device browser storage: accounts registered on this device, '
            'bookings, favorites, notifications, language & currency choice, '
            'and profile photo. Passwords are NOT stored as plain text; only a '
            'password hash (fingerprint) is kept. Browser storage can be read '
            'by anyone holding your device, so use a strong password that you '
            'do not use elsewhere. If you tick "Remember me", the app also '
            'stores your name, email, and phone number so you do not need to '
            'log in again. Clearing browser data removes all of this data.',
      ),
    ),
    BagianLegal(
      tr('Berbagi Data', 'Sharing Data'),
      tr(
        'Data pemesanan hanya dibagikan kepada pengelola destinasi yang kamu '
            'pesan, untuk keperluan pemeriksaan tiket di lokasi. Data tidak '
            'dijual kepada pihak lain.',
        'Booking data is shared only with the operator of the destination '
            'you booked, for ticket checks on site. Data is never sold to '
            'third parties.',
      ),
    ),
    BagianLegal(
      tr('Hak Pengguna', 'User Rights'),
      tr(
        'Kamu dapat melihat dan mengubah data profil kapan saja melalui menu '
            'Profil, serta dapat keluar dari akun di perangkat mana pun.',
        'You can view and change your profile data at any time from the '
            'Profile menu, and log out of your account on any device.',
      ),
    ),
    BagianLegal(
      tr('Kontak Bantuan', 'Help Contact'),
      tr(
        'Pertanyaan tentang ketentuan, privasi, atau pesananmu dapat dilihat '
            'di menu Profil > Pusat Bantuan. Kontak resmi (email/telepon) '
            'belum tersedia selama aplikasi dalam tahap pengembangan dan akan '
            'dicantumkan di sini setelah ditetapkan oleh pengelola.',
        'Questions about these terms, privacy, or your bookings can be found '
            'in Profile > Help Center. An official contact (email/phone) is '
            'not available yet while the app is in development and will be '
            'listed here once set by the operator.',
      ),
    ),
  ];
}
