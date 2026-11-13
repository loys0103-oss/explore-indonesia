import 'package:flutter/material.dart';

import '../data/wisata_repository.dart';
import '../models/wisata.dart';
import '../theme/app_colors.dart';
import '../theme/app_teks.dart';
import '../theme/app_ukuran.dart';
import '../utils/format.dart';
import '../widgets/judul_bagian.dart';
import '../widgets/kartu_wisata.dart';
import '../widgets/kolom_isian.dart';
import '../widgets/lencana.dart';
import '../widgets/navigasi_bawah.dart';
import '../widgets/pesan_singkat.dart';
import '../widgets/tombol_utama.dart';

/// HALAMAN SEMENTARA (khusus Tahap 1).
///
/// Halaman ini seperti "etalase toko": memajang semua komponen dasar
/// supaya kita bisa memeriksa warna, font, tombol, dan kartu sebelum
/// membuat halaman sungguhan. Di Tahap 2 halaman awal diganti Splash Screen.
class GaleriKomponenScreen extends StatefulWidget {
  const GaleriKomponenScreen({super.key});

  @override
  State<GaleriKomponenScreen> createState() => _GaleriKomponenScreenState();
}

class _GaleriKomponenScreenState extends State<GaleriKomponenScreen> {
  final _repo = WisataRepository();
  late final Future<List<Wisata>> _wisataPopuler = _repo.ambilPopuler();

  // Kunci formulir: dipakai untuk menjalankan semua validator sekaligus.
  final _kunciForm = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  final Set<int> _favorit = {}; // id wisata yang diberi hati (sementara)
  int _menuAktif = 0;
  bool _sedangMemuat = false;

  @override
  void dispose() {
    // Bersihkan controller saat halaman ditutup supaya tidak boros memori.
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _cobaKirim() async {
    // validate() menjalankan semua validator di dalam Form.
    if (!_kunciForm.currentState!.validate()) return;
    setState(() => _sedangMemuat = true);
    await Future.delayed(const Duration(seconds: 1)); // pura-pura kirim
    if (!mounted) return; // halaman mungkin sudah ditutup
    setState(() => _sedangMemuat = false);
    tampilkanPesan(context, 'Isian valid: ${_emailController.text}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Galeri Komponen (Tahap 1)')),
      bottomNavigationBar: NavigasiBawah(
        indeksAktif: _menuAktif,
        onPilih: (i) {
          setState(() => _menuAktif = i);
          tampilkanPesan(context, 'Menu ke-${i + 1} dipilih');
        },
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppUkuran.tepiHalaman),
        children: [
          // ---------- 1. Warna ----------
          const JudulBagian(
            judul: '1. Warna',
            subjudul: 'Dari app_colors.dart',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _ContohWarna('Primer', AppColors.primer),
              _ContohWarna('Primer Tua', AppColors.primerTua),
              _ContohWarna('Primer Muda', AppColors.primerMuda),
              _ContohWarna('Navy', AppColors.navy),
              _ContohWarna('Teks', AppColors.teks),
              _ContohWarna('Pudar', AppColors.pudar),
              _ContohWarna('Latar', AppColors.latar),
              _ContohWarna('Aksen', AppColors.aksen),
              _ContohWarna('Sukses', AppColors.sukses),
              _ContohWarna('Bahaya', AppColors.bahaya),
            ],
          ),
          const SizedBox(height: 28),

          // ---------- 2. Huruf ----------
          const JudulBagian(judul: '2. Huruf'),
          const SizedBox(height: 8),
          Text('Temukan Destinasi Impianmu', style: AppTeks.judulBesar),
          const SizedBox(height: 4),
          Text('Judul halaman (22, ekstra tebal)', style: AppTeks.judulHalaman),
          Text('Judul kartu: Raja Ampat', style: AppTeks.judulKartu),
          Text(
            'Teks biasa untuk deskripsi wisata (Plus Jakarta Sans).',
            style: AppTeks.isi,
          ),
          Text('Teks kecil keterangan (Inter)', style: AppTeks.kecil),
          Text(Format.rupiah(350000), style: AppTeks.harga),
          const SizedBox(height: 28),

          // ---------- 3. Lencana ----------
          const JudulBagian(judul: '3. Lencana / Label'),
          const SizedBox(height: 10),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Lencana(teks: 'Bahari'),
              Lencana.sukses(teks: 'Siap Digunakan', ikon: Icons.circle),
              Lencana.peringatan(teks: 'Menunggu Pembayaran'),
              Lencana.bahaya(teks: 'Gagal'),
            ],
          ),
          const SizedBox(height: 28),

          // ---------- 4. Kartu wisata (data dari repository) ----------
          JudulBagian(
            judul: '4. Kartu Wisata',
            subjudul: 'Data contoh dari WisataRepository',
            teksAksi: 'Lihat Semua',
            onAksi: () => tampilkanPesan(
              context,
              'Halaman daftar wisata dibuat di Tahap 4',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 340,
            // FutureBuilder = menunggu "janji data" lalu menggambar hasilnya.
            child: FutureBuilder<List<Wisata>>(
              future: _wisataPopuler,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final daftar = snapshot.data ?? [];
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: daftar.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, i) {
                    final w = daftar[i];
                    final suka = _favorit.contains(w.id);
                    // Align = kartu tidak dipaksa setinggi daftar,
                    // tingginya mengikuti isi kartu sendiri.
                    return Align(
                      alignment: Alignment.topCenter,
                      child: KartuWisata(
                        wisata: w,
                        favorit: suka,
                        onTap: () => tampilkanPesan(
                          context,
                          'Membuka ${w.nama} (halaman detail di Tahap 5)',
                        ),
                        onFavorit: () {
                          setState(() {
                            suka ? _favorit.remove(w.id) : _favorit.add(w.id);
                          });
                          tampilkanPesan(
                            context,
                            suka
                                ? '${w.nama} dihapus dari favorit'
                                : '${w.nama} ditambahkan ke favorit',
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 28),

          // ---------- 5. Kolom isian + tombol ----------
          const JudulBagian(judul: '5. Kolom Isian & Tombol'),
          const SizedBox(height: 12),
          Form(
            key: _kunciForm,
            child: Column(
              children: [
                KolomIsian(
                  label: 'Email atau Nomor Telepon',
                  hint: 'Masukkan email atau nomor telepon',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: (isi) => (isi == null || isi.trim().isEmpty)
                      ? 'Email atau nomor telepon wajib diisi'
                      : null,
                ),
                const SizedBox(height: 16),
                KolomIsian(
                  label: 'Kata Sandi',
                  hint: '••••••••',
                  kataSandi: true,
                  validator: (isi) => (isi == null || isi.length < 8)
                      ? 'Kata sandi minimal 8 karakter'
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TombolUtama(
            label: 'Coba Validasi',
            ikon: Icons.arrow_forward,
            ikonDiKanan: true,
            sedangMemuat: _sedangMemuat,
            onPressed: _cobaKirim,
          ),
          const SizedBox(height: 12),
          TombolUtama(
            label: 'Tombol Sekunder',
            gaya: GayaTombol.sekunder,
            ikon: Icons.bookmark_border,
            onPressed: () => tampilkanPesan(context, 'Tombol sekunder ditekan'),
          ),
          const SizedBox(height: 12),
          TombolUtama(
            label: 'Tombol Bahaya',
            gaya: GayaTombol.bahaya,
            ikon: Icons.logout,
            onPressed: () =>
                tampilkanPesan(context, 'Contoh pesan gagal', gagal: true),
          ),
          const SizedBox(height: 12),
          TombolUtama(
            label: 'Tombol Garis',
            gaya: GayaTombol.garis,
            onPressed: () => tampilkanPesan(context, 'Tombol garis ditekan'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Kotak kecil contoh warna (hanya dipakai di galeri ini).
class _ContohWarna extends StatelessWidget {
  const _ContohWarna(this.nama, this.warna);
  final String nama;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Column(
        children: [
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: warna,
              borderRadius: BorderRadius.circular(AppUkuran.sudutKecil),
              border: Border.all(color: AppColors.garis),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            nama,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
