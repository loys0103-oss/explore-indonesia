import 'package:flutter/material.dart';

import '../../data/auth_repository.dart';
import '../../data/favorit_repository.dart';
import '../../data/notifikasi_repository.dart';
import '../../data/pesanan_server_repository.dart';
import '../../data/preferensi_repository.dart';
import '../../data/liburan_bersama_repository.dart';
import '../../models/filter_wisata.dart';
import '../../models/wisata.dart';
import '../../rute.dart';
import '../../utils/bahasa.dart';
import '../../utils/gambar_ulang.dart';
import '../../widgets/header_aplikasi.dart';
import '../../widgets/navigasi_bawah.dart';
import '../../widgets/pesan_singkat.dart';
import '../beranda/beranda_screen.dart';
import '../favorit/favorit_screen.dart';
import '../jelajah/jelajah_screen.dart';
import '../pesanan/pesanan_saya_server.dart';
import '../pesanan/pesanan_screen.dart';
import '../profil/profil_screen.dart';

/// Halaman utama setelah login: header + isi tab + navigasi bawah.
///
/// Perumpamaan: ini seperti "gedung" dengan 5 ruangan (tab). Navigasi bawah
/// adalah pintu-pintunya. IndexedStack menyimpan semua ruangan tetap "hidup",
/// jadi saat kembali ke tab sebelumnya, posisi gulir tidak hilang.
class UtamaScreen extends StatefulWidget {
  const UtamaScreen({super.key});

  // Nomor tab, supaya tidak salah menulis angka di banyak tempat.
  static const tabBeranda = 0;
  static const tabJelajah = 1;
  static const tabPesanan = 2;
  static const tabFavorit = 3;
  static const tabProfil = 4;

  /// Permintaan pindah tab dari halaman lain (misal "Kembali ke Beranda"
  /// di E-Tiket). Diisi nomor tab; UtamaScreen membacanya lalu mengosongkan.
  static final permintaanTab = ValueNotifier<int?>(null);

  /// Tutup semua halaman di atas Home, lalu buka [tab].
  /// Dipakai tombol "Kembali ke Beranda" supaya benar-benar ke tab Beranda,
  /// dari tab mana pun halaman itu dibuka.
  static void kembaliKeTab(BuildContext context, int tab) {
    permintaanTab.value = tab;
    Navigator.popUntil(context, ModalRoute.withName(Rute.beranda));
  }

  @override
  State<UtamaScreen> createState() => _UtamaScreenState();
}

class _UtamaScreenState extends State<UtamaScreen> {
  int _tab = UtamaScreen.tabBeranda;

  // Permintaan dari tab lain untuk membuka Jelajah dengan saringan tertentu.
  // Setiap permintaan menaikkan _versiJelajah, sehingga halaman Jelajah
  // dibuat ulang dengan isian awal yang baru.
  int _versiJelajah = 0;
  FilterWisata _filterJelajah = const FilterWisata();
  bool _fokusCari = false;

  @override
  void initState() {
    super.initState();
    UtamaScreen.permintaanTab.addListener(_bacaPermintaanTab);
    _bacaPermintaanTab();
    PreferensiRepository.instance.addListener(_preferensiBerubah);
    AuthRepository.instance.addListener(_periksaSesi);
    // Ambil pengumuman dari admin, supaya angka di ikon lonceng ikut benar.
    NotifikasiRepository.instance.muatPengumuman();
    // Penjaga: Home hanya untuk pengguna yang sudah masuk. Di Chrome,
    // orang bisa mengetik alamat /#/beranda langsung; kalau belum login,
    // arahkan ke Login (setelah layar pertama selesai digambar).
    if (!AuthRepository.instance.sudahMasuk) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, Rute.login, (_) => false);
      });
    } else if (LiburanBersamaRepository.undanganTertunda != null) {
      // Pengguna membuka tautan undangan sebelum login: setelah sampai di
      // Beranda, langsung buka halaman Gabung dengan kode tersebut.
      final kode = LiburanBersamaRepository.undanganTertunda;
      LiburanBersamaRepository.undanganTertunda = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushNamed(context, Rute.gabungLiburanBersama, arguments: kode);
      });
    }
  }

  /// Judul tab di header (mengikuti pilihan bahasa).
  static String _judulTab(int tab) => switch (tab) {
    UtamaScreen.tabBeranda => tr('Beranda', 'Home'),
    UtamaScreen.tabJelajah => tr('Jelajah', 'Explore'),
    UtamaScreen.tabPesanan => tr('Pesanan Saya', 'My Bookings'),
    UtamaScreen.tabFavorit => tr('Favorit', 'Favorites'),
    _ => tr('Profil', 'Profile'),
  };

  void _pindahTab(int tab) => setState(() => _tab = tab);

  /// Bahasa/mata uang berubah: gambar ulang semua tab TANPA membuatnya ulang,
  /// sehingga posisi gulir & isian setiap tab tetap terjaga.
  void _preferensiBerubah() {
    if (mounted) gambarUlangSemua(context as Element);
  }

  /// Server menolak sesi (token tidak berlaku, misalnya akun diblokir
  /// admin): tampilkan alasannya, lalu kembali ke halaman Login.
  void _periksaSesi() {
    final auth = AuthRepository.instance;
    final pesan = auth.pesanSesiBerakhir;
    if (auth.sudahMasuk || pesan == null || !mounted) return;
    auth.pesanSesiBerakhir = null;
    tampilkanPesan(context, pesan, gagal: true);
    Navigator.pushNamedAndRemoveUntil(context, Rute.login, (_) => false);
  }

  void _bacaPermintaanTab() {
    final tab = UtamaScreen.permintaanTab.value;
    if (tab == null) return;
    UtamaScreen.permintaanTab.value = null;
    if (mounted) setState(() => _tab = tab);
  }

  @override
  void dispose() {
    UtamaScreen.permintaanTab.removeListener(_bacaPermintaanTab);
    PreferensiRepository.instance.removeListener(_preferensiBerubah);
    AuthRepository.instance.removeListener(_periksaSesi);
    super.dispose();
  }

  /// Pindah ke tab Jelajah dengan saringan tertentu (misal kategori Pantai,
  /// atau kata kunci dari kotak pencarian Beranda).
  void _bukaJelajah(FilterWisata filter, {bool fokus = false}) {
    setState(() {
      _versiJelajah++;
      _filterJelajah = filter;
      _fokusCari = fokus;
      _tab = UtamaScreen.tabJelajah;
    });
  }

  /// Buka halaman Detail Wisata.
  void _bukaWisata(Wisata w) =>
      Navigator.pushNamed(context, Rute.detail, arguments: w.id);

  Future<void> _ubahFavorit(Wisata w) async {
    try {
      final jadiFavorit = await FavoritRepository.instance.ubah(w.id);
      if (!mounted) return;
      tampilkanPesan(
        context,
        jadiFavorit
            ? tr(
                '${w.nama} ditambahkan ke favorit',
                '${w.nama} added to favorites',
              )
            : tr(
                '${w.nama} dihapus dari favorit',
                '${w.nama} removed from favorites',
              ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      tampilkanPesan(context, e.pesan, gagal: true);
      // Belum masuk -> buka halaman Login.
      if (e.perluMasuk) Navigator.pushNamed(context, Rute.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Header & navigasi digambar ulang saat nama/foto, bahasa/mata uang,
    // atau jumlah notifikasi berubah.
    return ListenableBuilder(
      listenable: Listenable.merge([
        AuthRepository.instance,
        PreferensiRepository.instance,
        NotifikasiRepository.instance,
      ]),
      builder: (context, _) => _bangun(context),
    );
  }

  Widget _bangun(BuildContext context) {
    final pengguna = AuthRepository.instance.penggunaAktif;
    // Belum login: jangan muat apa pun, tunggu dialihkan ke Login.
    if (pengguna == null) return const Scaffold();

    // PopScope: tombol "kembali" (termasuk tombol Back di browser) dari tab
    // lain membawa ke Beranda dulu, bukan langsung keluar aplikasi.
    return PopScope(
      canPop: _tab == UtamaScreen.tabBeranda,
      onPopInvokedWithResult: (sudahKembali, _) {
        if (!sudahKembali) _pindahTab(UtamaScreen.tabBeranda);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              HeaderAplikasi(
                judul: _judulTab(_tab),
                namaPengguna: pengguna.nama,
                fotoByte: AuthRepository.instance.fotoProfil,
                jumlahBelumDibaca:
                    NotifikasiRepository.instance.jumlahBelumDibaca,
                onCari: () => _bukaJelajah(const FilterWisata(), fokus: true),
                onNotifikasi: () =>
                    Navigator.pushNamed(context, Rute.notifikasi),
                onProfil: () => _pindahTab(UtamaScreen.tabProfil),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    BerandaScreen(
                      onBukaJelajah: _bukaJelajah,
                      onBukaWisata: _bukaWisata,
                      onFavorit: _ubahFavorit,
                      onBukaTips: () => Navigator.pushNamed(context, Rute.tips),
                    ),
                    JelajahScreen(
                      key: ValueKey(_versiJelajah),
                      filterAwal: _filterJelajah,
                      fokusCari: _fokusCari,
                      onBukaWisata: _bukaWisata,
                      onFavorit: _ubahFavorit,
                    ),
                    // Mode server (Langkah 7B): pesanan dari API Laravel.
                    if (PesananServerRepository.pakaiApi)
                      PesananSayaServer(
                        onBukaJelajah: () => _bukaJelajah(const FilterWisata()),
                      )
                    else
                      PesananScreen(
                        onBukaJelajah: () => _bukaJelajah(const FilterWisata()),
                      ),
                    FavoritScreen(
                      onBukaJelajah: () => _bukaJelajah(const FilterWisata()),
                      onBukaWisata: _bukaWisata,
                      onFavorit: _ubahFavorit,
                    ),
                    ProfilScreen(onPindahTab: _pindahTab),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: NavigasiBawah(
          indeksAktif: _tab,
          onPilih: _pindahTab,
        ),
      ),
    );
  }
}
