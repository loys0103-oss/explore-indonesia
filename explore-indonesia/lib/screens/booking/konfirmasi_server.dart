import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/auth_repository.dart';
import '../../data/pemesanan_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../models/metode_pembayaran.dart';
import '../../models/pesanan_server.dart';
import '../../rute.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_teks.dart';
import '../../theme/app_ukuran.dart';
import '../../utils/bahasa.dart';
import '../../utils/format.dart';
import '../../widgets/bilah_bawah.dart';
import '../../widgets/catatan_rupiah.dart';
import '../../widgets/gambar_wisata.dart';
import '../../widgets/kartu_putih.dart';
import '../../widgets/keadaan_kosong.dart';
import '../../widgets/pesan_singkat.dart';
import 'widgets/langkah_proses.dart';

/// Halaman Konfirmasi Pemesanan, mode SERVER (Langkah 7 Bagian A).
///
/// Di sini pengguna:
/// 1. memilih metode pembayaran (hanya yang aktif di admin),
/// 2. boleh memasukkan kode promo,
/// 3. melihat rincian harga yang DIHITUNG SERVER, lalu
/// 4. menekan "Buat Pesanan" -> pesanan tersimpan di tabel `pemesanan`
///    dengan status "Menunggu Pembayaran".
class KonfirmasiServer extends StatefulWidget {
  const KonfirmasiServer({super.key, required this.draf});
  final DrafPesananServer draf;

  @override
  State<KonfirmasiServer> createState() => _KonfirmasiServerState();
}

class _KonfirmasiServerState extends State<KonfirmasiServer> {
  final _repo = PesananServerRepository.instance;
  final _promo = TextEditingController();

  late Future<List<MetodePembayaran>> _daftarMetode = _ambilMetode();
  MetodePembayaran? _dipilih;

  /// Kode promo yang sedang diminta untuk dihitung (null = tanpa promo).
  String? _kodeDiminta;
  RincianHarga? _rincian;
  String? _galatHitung;
  bool _menghitung = false;
  bool _membuat = false;

  /// Nomor urut permintaan hitung; jawaban lama (basi) diabaikan.
  int _urutan = 0;

  Future<List<MetodePembayaran>> _ambilMetode() => PemesananRepository.instance
      .ambilMetodePembayaran()
      .then((d) => d.where((m) => m.idServer != null).toList());

  @override
  void dispose() {
    _promo.dispose();
    super.dispose();
  }

  Future<void> _hitung() async {
    final metode = _dipilih;
    if (metode == null) return;
    final urutan = ++_urutan;
    setState(() {
      _menghitung = true;
      _galatHitung = null;
    });
    try {
      final r = await _repo.hitung(
        destinasiId: widget.draf.wisata.id,
        jumlah: widget.draf.jumlahOrang,
        metode: metode,
        kodePromo: _kodeDiminta,
      );
      if (!mounted || urutan != _urutan) return;
      setState(() {
        _rincian = r;
        _menghitung = false;
      });
    } on PemesananException catch (e) {
      if (!mounted || urutan != _urutan) return;
      setState(() {
        _rincian = null;
        _galatHitung = e.pesan;
        _menghitung = false;
      });
    }
  }

  void _pilihMetode(MetodePembayaran m) {
    if (_membuat) return;
    setState(() => _dipilih = m);
    _hitung();
  }

  void _pakaiPromo() {
    FocusScope.of(context).unfocus();
    final kode = _promo.text.trim();
    if (kode.isEmpty) return;
    if (_dipilih == null) {
      tampilkanPesan(
        context,
        tr(
          'Pilih metode pembayaran dulu, lalu pakai kode promo.',
          'Choose a payment method first, then apply the promo code.',
        ),
        gagal: true,
      );
      return;
    }
    _kodeDiminta = kode;
    _hitung();
  }

  void _hapusPromo() {
    _promo.clear();
    _kodeDiminta = null;
    _hitung();
  }

  Future<void> _buat() async {
    final metode = _dipilih;
    final rincian = _rincian;
    if (_membuat || metode == null || rincian == null || _menghitung) return;
    setState(() => _membuat = true);
    try {
      final pesanan = await _repo.buat(
        draf: widget.draf,
        metode: metode,
        // Hanya promo yang SUDAH diterima server yang dikirim.
        kodePromo: rincian.kodePromo,
      );
      if (!mounted) return;
      // Detail, Booking, dan Konfirmasi dibuang dari tumpukan supaya
      // tombol kembali tidak membuat pesanan ganda.
      Navigator.pushNamedAndRemoveUntil(
        context,
        Rute.pesananDibuat,
        ModalRoute.withName(Rute.beranda),
        arguments: pesanan,
      );
    } on PemesananException catch (e) {
      if (!mounted) return;
      setState(() => _membuat = false);
      tampilkanPesan(context, e.pesan, gagal: true);
      _hitung(); // mis. kuota promo baru saja habis -> hitung ulang
    }
  }

  @override
  Widget build(BuildContext context) {
    final judul = AppBar(
      title: Text(tr('Konfirmasi Pemesanan', 'Booking Confirmation')),
    );
    if (!AuthRepository.instance.sudahMasuk) {
      return Scaffold(
        appBar: judul,
        body: KeadaanKosong(
          ikon: Icons.lock_outline,
          judul: tr('Masuk dulu', 'Log in first'),
          pesan: tr(
            'Masuk ke akunmu untuk memesan tiket.',
            'Log in to your account to book tickets.',
          ),
          labelTombol: tr('Masuk', 'Log In'),
          onTombol: () => Navigator.pushNamed(context, Rute.login),
        ),
      );
    }

    final d = widget.draf;
    final r = _rincian;
    final bisaDibuat =
        _dipilih != null && r != null && !_menghitung && !_membuat;

    return Scaffold(
      appBar: judul,
      bottomNavigationBar: BilahBawah(
        label: tr('Total Pembayaran', 'Total Payment'),
        nilai: r == null ? '-' : Format.rupiah(r.total),
        labelTombol: tr('Buat Pesanan', 'Place Booking'),
        ikonTombol: null,
        sedangMemuat: _membuat,
        onTombol: bisaDibuat ? _buat : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppUkuran.tepiHalaman,
          4,
          AppUkuran.tepiHalaman,
          24,
        ),
        children: [
          const LangkahProses(aktif: 0),
          const SizedBox(height: 16),
          const CatatanRupiah(),

          // ---- Destinasi & jadwal ----
          KartuPutih(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                GambarWisata(
                  url: d.wisata.fotoUtama,
                  width: 84,
                  height: 84,
                  radius: AppUkuran.sudutSedang,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.wisata.nama,
                        style: AppTeks.jakarta(
                          16.5,
                          tebal: FontWeight.w800,
                          warna: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Format.tanggal(d.tanggalKunjungan),
                        style: AppTeks.jakarta(13, warna: AppColors.teks),
                      ),
                      Text(
                        tr('${d.jumlahOrang} orang', '${d.jumlahOrang} people'),
                        style: AppTeks.jakarta(13, warna: AppColors.teks),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Data pemesan ----
          KartuPutih(
            judul: tr('Informasi Pemesan', 'Booker Information'),
            ikonJudul: Icons.badge_outlined,
            aksi: TextButton(
              onPressed: _membuat ? null : () => Navigator.pop(context),
              child: Text(tr('Ubah', 'Edit')),
            ),
            child: Column(
              children: [
                BarisRincian(
                  label: tr('Nama lengkap', 'Full name'),
                  nilai: d.namaPemesan,
                ),
                BarisRincian(label: 'Email', nilai: d.emailPemesan),
                BarisRincian(
                  label: tr('Telepon', 'Phone'),
                  nilai: d.teleponPemesan,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Metode pembayaran ----
          KartuPutih(
            judul: tr('Metode Pembayaran', 'Payment Method'),
            ikonJudul: Icons.account_balance_wallet_outlined,
            child: FutureBuilder<List<MetodePembayaran>>(
              future: _daftarMetode,
              builder: (context, hasil) {
                if (hasil.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (hasil.hasError) {
                  final e = hasil.error;
                  return _BarisGagal(
                    pesan: e is ApiException
                        ? e.pesan
                        : tr(
                            'Metode pembayaran gagal dimuat.',
                            'Payment methods could not be loaded.',
                          ),
                    onCobaLagi: () =>
                        setState(() => _daftarMetode = _ambilMetode()),
                  );
                }
                final daftar = hasil.data!;
                if (daftar.isEmpty) {
                  return Text(
                    tr(
                      'Belum ada metode pembayaran yang aktif.',
                      'No payment method is active yet.',
                    ),
                    style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
                  );
                }
                return Column(
                  children: [
                    for (final m in daftar)
                      _PilihanMetode(
                        metode: m,
                        dipilih: _dipilih?.idServer == m.idServer,
                        onTap: () => _pilihMetode(m),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // ---- Kode promo ----
          KartuPutih(
            judul: tr('Kode Promo', 'Promo Code'),
            ikonJudul: Icons.local_offer_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promo,
                        enabled: !_membuat,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: tr(
                            'Contoh: NUSANTARA30',
                            'E.g. NUSANTARA30',
                          ),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _pakaiPromo(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (r?.kodePromo != null)
                      TextButton(
                        onPressed: _membuat ? null : _hapusPromo,
                        child: Text(tr('Hapus', 'Remove')),
                      )
                    else
                      FilledButton(
                        onPressed: _membuat ? null : _pakaiPromo,
                        child: Text(tr('Pakai', 'Apply')),
                      ),
                  ],
                ),
                if (r?.kodePromo != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Promo ${r!.kodePromo} dipakai: diskon ${r.persenDiskon}%',
                      'Promo ${r.kodePromo} applied: ${r.persenDiskon}% off',
                    ),
                    style: AppTeks.jakarta(
                      13,
                      tebal: FontWeight.w700,
                      warna: AppColors.sukses,
                    ),
                  ),
                ],
                if (r?.promoGalat != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    r!.promoGalat!,
                    style: AppTeks.jakarta(13, warna: AppColors.bahaya),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- Rincian harga (dari server) ----
          KartuPutih(
            judul: tr('Rincian Pembayaran', 'Payment Details'),
            ikonJudul: Icons.receipt_long_outlined,
            child: _rincianHarga(),
          ),
          const SizedBox(height: 10),
          Text(
            tr(
              'Total dihitung oleh server. Setelah pesanan dibuat, tanggal dan jumlah orang tidak dapat diubah.',
              'The total is calculated by the server. After the booking is placed, the date and number of people cannot be changed.',
            ),
            textAlign: TextAlign.center,
            style: AppTeks.kecil,
          ),
        ],
      ),
    );
  }

  Widget _rincianHarga() {
    if (_dipilih == null) {
      return Text(
        tr(
          'Pilih metode pembayaran untuk melihat total.',
          'Choose a payment method to see the total.',
        ),
        style: AppTeks.jakarta(13.5, warna: AppColors.pudar),
      );
    }
    if (_menghitung) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_galatHitung != null) {
      return _BarisGagal(pesan: _galatHitung!, onCobaLagi: _hitung);
    }
    final r = _rincian;
    if (r == null) return const SizedBox.shrink();
    return Column(
      children: [
        BarisRincian(
          label: tr(
            '${r.jumlah} orang × ${Format.rupiah(r.hargaSatuan)}',
            '${r.jumlah} people × ${Format.rupiah(r.hargaSatuan)}',
          ),
          nilai: Format.rupiah(r.subtotal),
        ),
        if (r.kodePromo != null)
          BarisRincian(
            label: tr(
              'Diskon ${r.kodePromo} (${r.persenDiskon}%)',
              '${r.kodePromo} discount (${r.persenDiskon}%)',
            ),
            nilai: '−${Format.rupiah(r.diskon)}',
            warnaNilai: AppColors.sukses,
          ),
        BarisRincian(
          label: tr('Biaya admin ${r.metode}', '${r.metode} admin fee'),
          nilai: r.biayaAdmin == 0
              ? tr('Gratis', 'Free')
              : Format.rupiah(r.biayaAdmin),
          warnaNilai: r.biayaAdmin == 0 ? AppColors.sukses : null,
        ),
        const Divider(height: 20),
        BarisRincian(
          label: tr('Total Pembayaran', 'Total Payment'),
          nilai: Format.rupiah(r.total),
          tebal: true,
        ),
      ],
    );
  }
}

class _PilihanMetode extends StatelessWidget {
  const _PilihanMetode({
    required this.metode,
    required this.dipilih,
    required this.onTap,
  });

  final MetodePembayaran metode;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Material transparan: efek sentuh ListTile terlihat di atas kartu putih.
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        selected: dipilih,
        button: true,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: onTap,
          leading: Icon(
            dipilih ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: dipilih ? AppColors.primer : AppColors.pudar,
          ),
          title: Text(
            metode.nama,
            style: AppTeks.jakarta(
              14.5,
              tebal: FontWeight.w700,
              warna: AppColors.navy,
            ),
          ),
          subtitle: Text(
            metode.biaya == 0
                ? tr('Tanpa biaya admin', 'No admin fee')
                : tr(
                    'Biaya admin ${Format.rupiah(metode.biaya)}',
                    'Admin fee ${Format.rupiah(metode.biaya)}',
                  ),
            style: AppTeks.inter(12, warna: AppColors.teks),
          ),
        ),
      ),
    );
  }
}

class _BarisGagal extends StatelessWidget {
  const _BarisGagal({required this.pesan, required this.onCobaLagi});
  final String pesan;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.error_outline, size: 18, color: AppColors.bahaya),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            pesan,
            style: AppTeks.jakarta(13, warna: AppColors.bahaya),
          ),
        ),
        TextButton(
          onPressed: onCobaLagi,
          child: Text(tr('Coba Lagi', 'Try Again')),
        ),
      ],
    );
  }
}
