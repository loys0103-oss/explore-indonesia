import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/pemesanan_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../models/detail_wisata.dart';
import '../../models/draf_pemesanan.dart';
import '../../models/pesanan_server.dart';
import '../../models/tiket.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/format.dart';
import '../../utils/validator.dart';
import '../../widgets/bilah_bawah.dart';
import '../../widgets/catatan_rupiah.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/kolom_isian.dart';
import '../../widgets/lencana.dart';
import '../../widgets/pesan_singkat.dart';
import '../../utils/bahasa.dart';
import '../../widgets/catatan_bahasa_asli.dart';

/// Halaman Pemesanan Tiket (design/Booking Screen.png).
///
/// Dibuka dari Detail dengan argumen [DetailWisata].
/// Pengguna memilih tanggal, jumlah tiket, dan mengisi data pemesan.
/// Tombol "Lanjutkan" memeriksa semua isian, lalu membuka halaman
/// Konfirmasi (pesanan BELUM dibuat).
///
/// Ada dua mode (lihat [PesananServerRepository.pakaiApi]):
/// - SERVER (aplikasi sungguhan, Langkah 7): satu penghitung "Jumlah orang"
///   dengan harga destinasi dari Supabase. Ini baru PERKIRAAN: total akhir
///   (promo + biaya admin) dihitung server di halaman Konfirmasi.
///   Email = email akun (tidak bisa diubah di sini).
/// - LOKAL (tes lama): jenis tiket Dewasa/Anak dari data contoh.
class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DetailWisata? _detail;

  final _kunciForm = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _email;
  late final TextEditingController _telepon;

  DateTime? _tanggal; // null = belum dipilih
  final Map<int, int> _jumlah = {}; // id tiket -> jumlah
  bool _tampilkanError = false; // error tanggal & tiket muncul setelah klik

  static const _jumlahHariPilihan = 14;

  /// Mode server (lihat keterangan kelas).
  final bool _modeServer = PesananServerRepository.pakaiApi;

  /// Mode server: satu "tiket" = 1 orang, harga = harga destinasi.
  /// Batas 20 orang sama dengan batas di server.
  Tiket get _tiketServer => Tiket(
    id: 0,
    wisataId: _detail!.wisata.id,
    jenis: tr('Pengunjung', 'Visitor'),
    keterangan: 'Harga tiket masuk per orang',
    keteranganEn: 'Entry ticket price per person',
    harga: _detail!.wisata.hargaMulai,
    maksPerPesanan: 20,
  );

  List<Tiket> get _daftarTiket => _modeServer ? [_tiketServer] : _detail!.tiket;

  @override
  void initState() {
    super.initState();
    // Data pemesan otomatis diisi dari akun (masih bisa diubah).
    final p = AuthRepository.instance.penggunaAktif;
    _nama = TextEditingController(text: p?.nama ?? '');
    _email = TextEditingController(text: p?.email ?? '');
    _telepon = TextEditingController(text: p?.telepon ?? '');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final argumen = ModalRoute.of(context)?.settings.arguments;
    if (_detail == null && argumen is DetailWisata) _detail = argumen;
  }

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _telepon.dispose();
    super.dispose();
  }

  DateTime get _hariIni {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  DrafPemesanan _draf() => DrafPemesanan(
    wisata: _detail!.wisata,
    tanggalKunjungan: _tanggal ?? _hariIni,
    jumlahPerTiket: Map.of(_jumlah),
    daftarTiket: _daftarTiket,
    namaPemesan: _nama.text,
    emailPemesan: _email.text,
    teleponPemesan: _telepon.text,
    biayaLayanan: PemesananRepository.biayaLayanan,
  );

  String? get _errorTanggal {
    if (_tanggal == null) {
      return tr(
        'Pilih tanggal kunjungan terlebih dahulu',
        'Please choose a visit date first',
      );
    }
    if (_tanggal!.isBefore(_hariIni)) {
      return tr(
        'Tanggal kunjungan tidak boleh di masa lalu',
        'The visit date cannot be in the past',
      );
    }
    return null;
  }

  String? get _errorTiket => _draf().jumlahTiket < 1
      ? (_modeServer
            ? tr('Minimal 1 orang', 'At least 1 person')
            : tr('Pilih minimal 1 tiket', 'Choose at least 1 ticket'))
      : null;

  void _ubahJumlah(Tiket t, int selisih) {
    final baru = ((_jumlah[t.id] ?? 0) + selisih).clamp(0, t.maksPerPesanan);
    setState(() => _jumlah[t.id] = baru);
  }

  Future<void> _pilihTanggalLain() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggal ?? _hariIni,
      firstDate: _hariIni, // tidak bisa memilih tanggal yang sudah lewat
      lastDate: _hariIni.add(const Duration(days: 180)),
      helpText: tr('Pilih tanggal kunjungan', 'Choose a visit date'),
      cancelText: tr('Batal', 'Cancel'),
      confirmText: tr('Pilih', 'Choose'),
    );
    if (hasil != null) setState(() => _tanggal = hasil);
  }

  void _lanjutkan() {
    setState(() => _tampilkanError = true);
    final formValid = _kunciForm.currentState!.validate();
    if (!formValid || _errorTanggal != null || _errorTiket != null) {
      tampilkanPesan(
        context,
        _errorTanggal ??
            _errorTiket ??
            tr('Lengkapi data pemesan', 'Please complete the booker details'),
        gagal: true,
      );
      return;
    }
    if (_modeServer) {
      final draf = _draf();
      Navigator.pushNamed(
        context,
        Rute.konfirmasi,
        arguments: DrafPesananServer(
          wisata: draf.wisata,
          tanggalKunjungan: draf.tanggalKunjungan,
          jumlahOrang: draf.jumlahTiket,
          namaPemesan: draf.namaPemesan,
          emailPemesan: draf.emailPemesan,
          teleponPemesan: draf.teleponPemesan,
        ),
      );
      return;
    }
    Navigator.pushNamed(context, Rute.konfirmasi, arguments: _draf());
  }

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            tr(
              'Data destinasi tidak ditemukan.',
              'Destination data not found.',
            ),
          ),
        ),
      );
    }
    final draf = _draf();

    return Scaffold(
      appBar: AppBar(title: Text(tr('Pemesanan', 'Booking'))),
      bottomNavigationBar: BilahBawah(
        label: _modeServer
            ? tr(
                'Perkiraan (${draf.jumlahTiket} orang)',
                'Estimate (${draf.jumlahTiket} people)',
              )
            : tr(
                'Total Harga (${draf.jumlahTiket} tiket)',
                'Total Price (${draf.jumlahTiket} tickets)',
              ),
        nilai: Format.rupiah(draf.total),
        labelTombol: tr('Lanjutkan', 'Continue'),
        onTombol: _lanjutkan,
      ),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppUkuran.tepiHalaman,
            4,
            AppUkuran.tepiHalaman,
            24,
          ),
          children: [
            _KartuDestinasi(detail: d),
            const SizedBox(height: 16),
            // Muncul hanya saat mode USD: transaksi tetap dalam Rupiah.
            const CatatanRupiah(jarakBawah: 6),
            CatatanBahasaAsli(
              tampil: tanpaTerjemahan([
                for (final t in _daftarTiket) t.keteranganEn,
              ]),
              jarakBawah: 6,
            ),
            const SizedBox(height: 6),

            // ---- Tanggal ----
            _Judul(
              ikon: Icons.calendar_month_outlined,
              teks: tr('Pilih Tanggal Kunjungan', 'Choose Visit Date'),
              aksi: TextButton.icon(
                onPressed: _pilihTanggalLain,
                icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                label: Text(tr('Tanggal lain', 'Other date')),
              ),
            ),
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: _jumlahHariPilihan,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final hari = _hariIni.add(Duration(days: i));
                  return _ChipTanggal(
                    tanggal: hari,
                    dipilih: _tanggal == hari,
                    onTap: () => setState(() => _tanggal = hari),
                  );
                },
              ),
            ),
            if (_tanggal != null) ...[
              const SizedBox(height: 8),
              Text(
                tr(
                  'Kunjungan: ${Format.tanggal(_tanggal!)}',
                  'Visit: ${Format.tanggal(_tanggal!)}',
                ),
                style: AppTeks.jakarta(
                  13.5,
                  tebal: FontWeight.w700,
                  warna: AppColors.primer,
                ),
              ),
            ],
            if (_tampilkanError && _errorTanggal != null)
              _PesanError(_errorTanggal!),
            const SizedBox(height: 22),

            // ---- Tiket ----
            _Judul(
              ikon: _modeServer
                  ? Icons.groups_outlined
                  : Icons.confirmation_number_outlined,
              teks: _modeServer
                  ? tr('Jumlah Orang', 'Number of People')
                  : tr('Pilih Kategori Tiket', 'Choose Ticket Type'),
            ),
            for (final t in _daftarTiket) ...[
              _BarisTiket(
                tiket: t,
                jumlah: _jumlah[t.id] ?? 0,
                onKurang: () => _ubahJumlah(t, -1),
                onTambah: () => _ubahJumlah(t, 1),
              ),
              const SizedBox(height: 10),
            ],
            if (_tampilkanError && _errorTiket != null)
              _PesanError(_errorTiket!),
            const SizedBox(height: 14),

            // ---- Data pemesan ----
            KartuPutih(
              judul: tr('Data Pemesan', 'Booker Details'),
              ikonJudul: Icons.badge_outlined,
              child: Column(
                children: [
                  KolomIsian(
                    label: tr(
                      'Nama Lengkap (sesuai KTP/Paspor)',
                      'Full Name (as on ID/Passport)',
                    ),
                    controller: _nama,
                    ikonAwal: Icons.person_outline,
                    validator: Validator.nama,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 14),
                  KolomIsian(
                    label: tr(
                      'Email (untuk pengiriman e-tiket)',
                      'Email (to receive the e-ticket)',
                    ),
                    controller: _email,
                    ikonAwal: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validator.email,
                    textInputAction: TextInputAction.next,
                    // Mode server: pesanan selalu memakai email akun.
                    aktif: !_modeServer,
                  ),
                  const SizedBox(height: 14),
                  KolomIsian(
                    label: tr(
                      'Nomor Telepon / WhatsApp',
                      'Phone Number / WhatsApp',
                    ),
                    hint: '08xxxxxxxxxx',
                    controller: _telepon,
                    ikonAwal: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: Validator.telepon,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ---- Ringkasan biaya ----
            KartuPutih(
              judul: tr('Ringkasan Pembayaran', 'Payment Summary'),
              ikonJudul: Icons.receipt_long_outlined,
              child: Column(
                children: [
                  if (draf.tiketDipilih.isEmpty)
                    Text(
                      tr(
                        'Belum ada tiket dipilih.',
                        'No tickets selected yet.',
                      ),
                      style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
                    ),
                  for (final (t, n) in draf.tiketDipilih)
                    BarisRincian(
                      label: _modeServer
                          ? tr(
                              '$n orang × ${Format.rupiah(t.harga)}',
                              '$n people × ${Format.rupiah(t.harga)}',
                            )
                          : tr(
                              '${n}x Tiket ${t.jenis}',
                              '${n}x ${trNama(t.jenis)} Ticket',
                            ),
                      nilai: Format.rupiah(t.harga * n),
                    ),
                  if (_modeServer) ...[
                    const Divider(height: 20),
                    BarisRincian(
                      label: tr('Perkiraan', 'Estimate'),
                      nilai: Format.rupiah(draf.total),
                      tebal: true,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(
                        'Kode promo, biaya admin metode pembayaran, dan total akhir dihitung server di halaman berikutnya.',
                        'Promo code, payment method admin fee, and the final total are calculated by the server on the next page.',
                      ),
                      style: AppTeks.kecil,
                    ),
                  ] else ...[
                    BarisRincian(
                      label: tr('Biaya layanan', 'Service fee'),
                      nilai: draf.biayaLayanan == 0
                          ? tr('Gratis', 'Free')
                          : Format.rupiah(draf.biayaLayanan),
                      warnaNilai: draf.biayaLayanan == 0
                          ? AppColors.sukses
                          : null,
                    ),
                    const Divider(height: 20),
                    BarisRincian(
                      label: tr('Total Pembayaran', 'Total Payment'),
                      nilai: Format.rupiah(draf.total),
                      tebal: true,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuDestinasi extends StatelessWidget {
  const _KartuDestinasi({required this.detail});
  final DetailWisata detail;

  @override
  Widget build(BuildContext context) {
    final w = detail.wisata;
    return KartuPutih(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          GambarWisata(
            url: w.fotoUtama,
            width: 84,
            height: 72,
            radius: AppUkuran.sudutSedang,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Lencana(
                  teks: tr(
                    'Tiket Masuk • ${detail.namaKategori}',
                    'Entry Ticket • ${trNama(detail.namaKategori)}',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  w.nama,
                  style: AppTeks.jakarta(
                    16,
                    tebal: FontWeight.w800,
                    warna: AppColors.navy,
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.primer,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        w.lokasi,
                        style: AppTeks.inter(12, warna: AppColors.teks),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul({required this.ikon, required this.teks, this.aksi});
  final IconData ikon;
  final String teks;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(ikon, size: 20, color: AppColors.primer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              teks,
              style: AppTeks.jakarta(
                16,
                tebal: FontWeight.w800,
                warna: AppColors.navy,
              ),
            ),
          ),
          ?aksi,
        ],
      ),
    );
  }
}

class _ChipTanggal extends StatelessWidget {
  const _ChipTanggal({
    required this.tanggal,
    required this.dipilih,
    required this.onTap,
  });

  final DateTime tanggal;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = dipilih ? AppColors.putih : AppColors.navy;
    return Semantics(
      selected: dipilih,
      button: true,
      child: Material(
        color: dipilih ? AppColors.primer : AppColors.putih,
        borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
        elevation: dipilih ? 3 : 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
          onTap: onTap,
          child: Container(
            width: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppUkuran.sudutSedang),
              border: Border.all(
                color: dipilih ? AppColors.primer : AppColors.garis,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  Format.hariPendek(tanggal),
                  style: AppTeks.inter(11.5, warna: warna),
                ),
                Text(
                  '${tanggal.day}',
                  style: AppTeks.jakarta(
                    20,
                    tebal: FontWeight.w800,
                    warna: warna,
                  ),
                ),
                Text(
                  Format.bulanPendek(tanggal),
                  style: AppTeks.inter(11, warna: warna),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarisTiket extends StatelessWidget {
  const _BarisTiket({
    required this.tiket,
    required this.jumlah,
    required this.onKurang,
    required this.onTambah,
  });

  final Tiket tiket;
  final int jumlah;
  final VoidCallback onKurang;
  final VoidCallback onTambah;

  @override
  Widget build(BuildContext context) {
    final bisaTambah = jumlah < tiket.maksPerPesanan;
    return KartuPutih(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trNama(tiket.jenis),
                  style: AppTeks.jakarta(
                    15.5,
                    tebal: FontWeight.w800,
                    warna: AppColors.navy,
                  ),
                ),
                Text(
                  tr(
                    '${teksData(tiket.keterangan, tiket.keteranganEn)} • maks. ${tiket.maksPerPesanan}',
                    '${teksData(tiket.keterangan, tiket.keteranganEn)} • max. ${tiket.maksPerPesanan}',
                  ),
                  style: AppTeks.inter(12, warna: AppColors.teks),
                ),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    text: Format.rupiah(tiket.harga),
                    style: AppTeks.jakarta(
                      14.5,
                      tebal: FontWeight.w800,
                      warna: AppColors.primer,
                    ),
                    children: [
                      TextSpan(
                        text: tr(' / orang', ' / person'),
                        style: AppTeks.inter(12, warna: AppColors.teks),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.latarLembut,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: tr(
                    'Kurangi ${tiket.jenis}',
                    'Decrease ${trNama(tiket.jenis)}',
                  ),
                  onPressed: jumlah > 0 ? onKurang : null,
                  icon: const Icon(Icons.remove),
                  color: AppColors.primer,
                ),
                SizedBox(
                  width: 24,
                  child: Text(
                    '$jumlah',
                    textAlign: TextAlign.center,
                    style: AppTeks.jakarta(
                      17,
                      tebal: FontWeight.w800,
                      warna: AppColors.navy,
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: tr(
                    'Tambah ${tiket.jenis}',
                    'Increase ${trNama(tiket.jenis)}',
                  ),
                  onPressed: bisaTambah ? onTambah : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PesanError extends StatelessWidget {
  const _PesanError(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: AppColors.bahaya),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              teks,
              style: AppTeks.inter(12.5, warna: AppColors.bahaya),
            ),
          ),
        ],
      ),
    );
  }
}
