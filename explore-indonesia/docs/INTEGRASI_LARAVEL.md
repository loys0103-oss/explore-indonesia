# Integrasi Flutter ↔ Laravel — Explore Indonesia

> **Status dokumen:** sesuai kondisi kode per **18 Nov 2026** (Langkah 0–7 selesai: A, B, dan C;
> Tahap 7 "mengunci admin" selesai, lihat §2.1).
> Dokumen versi sebelumnya berisi *rancangan* tabel berbahasa Inggris
> (`destinations`, `bookings`, …). Rancangan itu **tidak dipakai**: tabel
> yang benar-benar dibuat mengikuti data admin (`DATA_AWAL` di
> `backend-eksplore/resources/admin/index.html`), lihat §2.

Daftar isi

1. [Gambaran besar](#1-gambaran-besar)
2. [Backend Laravel yang sudah ada](#2-backend-laravel-yang-sudah-ada)
3. [Cara Flutter memanggil API](#3-cara-flutter-memanggil-api)
4. [Status per layar Flutter](#4-status-per-layar-flutter)
5. [Pemetaan kolom destinasi → model `Wisata`](#5-pemetaan-kolom-destinasi--model-wisata)
6. [Rencana langkah berikutnya](#6-rencana-langkah-berikutnya)
7. [Batasan yang diketahui](#7-batasan-yang-diketahui)
8. [Cara menjalankan & mengetes](#8-cara-menjalankan--mengetes)

---

## 1. Gambaran besar

```
                 ┌──────────────────────────────┐
 Admin web  ───► │  Laravel (backend-eksplore)  │ ───► Supabase (PostgreSQL)
 (/admin)        │  http://127.0.0.1:8000/api   │      schema "laravel"
 Flutter    ───► │                              │
 (Chrome)        └──────────────────────────────┘
```

- **Satu backend** untuk admin dan aplikasi Flutter.
- Nama tabel & kolom **mengikuti `DATA_AWAL` di file admin** (bahasa
  Indonesia, beberapa memakai huruf besar di tengah, mis. `jamBuka`,
  `hargaRata`, `tglPesan`). Flutter yang menyesuaikan, bukan sebaliknya.
- Hanya ada satu jenis admin (Admin Utama). API yang mengubah data atau
  menampilkan data pribadi **dikunci untuk Admin Utama** yang sudah login (§2.1).

## 2. Backend Laravel yang sudah ada

Semua tabel ada di schema `laravel` Supabase. Setiap tabel punya alamat:
`GET /api/{tabel}`, `GET /api/{tabel}/{id}`, `POST /api/{tabel}`,
`PUT/PATCH /api/{tabel}/{id}`, `DELETE /api/{tabel}/{id}`.
Siapa yang boleh memakainya dijelaskan di §2.1.

| Tabel | Kolom | Dipakai admin | Dipakai Flutter |
|---|---|---|---|
| `destinasi` | nama, provinsi, kategori, harga, rating, status, populer, deskripsi, alamat, **ringkasan, jamBuka, latitude, longitude, label, subkategori, foto** | ✅ | ✅ Beranda, Jelajah, Detail, Favorit |
| `aktivitas` | nama, destinasi *(nama)*, harga, kuota, status, deskripsi | ✅ | ✅ Detail (status Aktif) |
| `kuliner` | nama, destinasi *(nama)*, jenis, hargaRata, jamBuka, rating, status | ✅ | ✅ Detail (status Aktif) |
| `tips` | judul, kategori, ringkasan, status | ✅ | ❓ perlu keputusan (§6) |
| `pembayaran` | nama, jenis, biaya, aktif | ✅ | ✅ Metode Pembayaran (yang aktif) |
| `promo` | kode, diskon, untuk, berlaku, kuota, terpakai, aktif | ✅ | ✅ kode promo di Konfirmasi (dicek server) |
| `pengguna` | nama, email, hp, **password** *(hash, tidak pernah dikirim API)*, bergabung, status | ✅ | ✅ Daftar, Login, Profil, Keluar |
| `favorit` *(baru, Langkah 6)* | pengguna_id, destinasi_id, dibuat. Unik per pasangan; ikut terhapus kalau pengguna/destinasi dihapus | — (tidak ada menu di admin) | ✅ tombol hati, layar Favorit, angka di Profil |
| `pemesanan` | kode, nama, email, hp, destinasi *(nama)*, tglPesan, tglKunjung, jumlah, total, metode, status, **pengguna_id, tanggalKunjungan, hargaSatuan, kodePromo, diskon, biayaAdmin** | ✅ (+ detail promo & biaya admin) | ✅ membuat pesanan (A), "Saya sudah bayar" & Pesanan Saya (B), e-tiket (C) |
| `ulasan` | nama, destinasi *(nama)*, rating, komentar, tanggal, status, **pengguna_id, pemesanan_id** *(unik)* | ✅ (moderasi Tampilkan/Sembunyikan) | ✅ Detail (status Tampil) + jumlah ulasan; menulis ulasan setelah pesanan Selesai (7C) |
| `notifikasi` | judul, pesan, tujuan, tanggal | ✅ | ✅ Notifikasi (tujuan "Semua pengguna") |

Alamat tambahan:

| Alamat | Isi | Dipakai oleh |
|---|---|---|
| `GET /api/admin/semua` 🛡️ | kesepuluh tabel sekaligus, lengkap (±2,6 detik). Butuh token admin | admin saat dibuka |
| `POST /api/akun/daftar` | isi: nama, email, hp, password → pengguna baru (status Aktif, bergabung hari ini). Tidak memberi token | Flutter, Daftar |
| `POST /api/akun/masuk` | isi: identitas (email **atau** no. HP), password → `{token, pengguna}`. Diblokir → 403 | Flutter, Login |
| `GET /api/akun/profil` 🔒 | data pemilik token | Flutter, saat dibuka ulang |
| `PUT /api/akun/profil` 🔒 | isi: nama, hp (email tidak bisa diubah) | Flutter, Edit Profil |
| `POST /api/akun/keluar` 🔒 | menghapus token yang dipakai | Flutter, tombol Keluar |
| `GET /api/akun/favorit` 🔒 | favorit milik pemilik token, terbaru dulu: `[{id, destinasi_id, dibuat}]` | Flutter, tombol hati & layar Favorit |
| `POST /api/akun/favorit` 🔒 | isi: `{destinasi_id}`. Sudah ada → tidak dobel (200), baru → 201 | Flutter, hati ditekan |
| `DELETE /api/akun/favorit/{destinasi_id}` 🔒 | hapus dari favorit (yang memang tidak ada pun tetap 200) | Flutter, hati ditekan lagi |
| `POST /api/akun/pemesanan/hitung` 🔒 | isi: destinasi_id, jumlah, metode_id, kode_promo? → rincian harga (tidak menyimpan). Promo tidak sah → total tanpa promo + `promoGalat` | Flutter, Konfirmasi |
| `POST /api/akun/pemesanan` 🔒 | isi: destinasi_id, tanggal (YYYY-MM-DD), jumlah, metode_id, kode_promo?, nama, hp → pesanan "Menunggu Pembayaran" (201). Promo tidak sah → 422 | Flutter, tombol Buat Pesanan |
| `GET /api/akun/pemesanan` 🔒 | pesanan milik saya, terbaru dulu (+ `destinasi_id`, `subtotal`) | Flutter, Pesanan Saya & angka Profil |
| `GET /api/akun/pemesanan/{id}` 🔒 | satu pesanan milik saya (milik orang lain → 404) | Flutter, Detail Pesanan |
| `POST /api/akun/pemesanan/{id}/bayar` 🔒 | "Saya sudah bayar": Menunggu Pembayaran → **Menunggu Konfirmasi** (status lain → 422) | Flutter, tombol Saya sudah bayar |
| `GET /api/akun/pemesanan/{id}/etiket` 🔒 | e-tiket: kode, destinasi, tanggal, jumlah, nama, `berlaku` (Dikonfirmasi = true, Selesai = false), `isiQr`. Status lain → 422 | Flutter, E-Tiket |
| `POST /api/akun/pemesanan/{id}/ulasan` 🔒 | isi: rating (1–5), komentar (10–1000 huruf). Hanya pesanan **Selesai**, sekali per pesanan → ulasan **Disembunyikan** (menunggu admin) | Flutter, Tulis Ulasan |
| `GET /api/destinasi/{id}/pelengkap` | `{ulasan: [status Tampil, terbaru dulu], aktivitas: [status Aktif], kuliner: [status Aktif]}` untuk satu destinasi | Flutter, halaman Detail Wisata |

🔒 = butuh header `Authorization: Bearer <token>` **wisatawan** (Laravel Sanctum, tabel
`personal_access_tokens`). Token admin ditolak di sini (403). Daftar & masuk dibatasi
**10 kali per menit** per alamat IP (lebih dari itu → 429).

### 2.1 Penguncian API (Tahap 7)

| Kelompok | Alamat | Siapa |
|---|---|---|
| **Terbuka** | `GET /api/destinasi` (hanya Aktif), `GET /api/destinasi/{id}/pelengkap` (destinasi non-Aktif → 404), `GET /api/aktivitas` & `/kuliner` (Aktif), `GET /api/tips` (Terbit), `GET /api/ulasan` (Tampil, tanpa `pengguna_id`/`pemesanan_id`), `GET /api/pembayaran` (aktif), `GET /api/notifikasi` (tujuan "Semua pengguna") | siapa saja (Flutter) |
| **Wisatawan** 🔒 | semua `/api/akun/...` kecuali daftar & masuk | token wisatawan |
| **Admin Utama** 🛡️ | `GET /api/admin/semua` (semua tabel lengkap), `GET /api/admin/profil`, `POST /api/admin/keluar`, semua `POST`/`PUT`/`PATCH`/`DELETE` tabel, `GET /api/{tabel}/{id}`, dan **seluruh** `/api/pengguna`, `/api/pemesanan`, `/api/promo` | token admin |

- `POST /api/admin/masuk` — isi: email, password → `{token, admin: {id, nama, email}}`.
  Dibatasi **5 kali per menit**. Token admin berlaku **12 jam**.
- Akun admin disimpan di tabel **`admin`** (terpisah dari `pengguna`), dibuat lewat
  `php artisan admin:buat` (menanyakan email, nama, dan kata sandi secara tersembunyi).
  Email yang sudah ada → perintah yang sama menawarkan ganti kata sandi (semua sesi lama dihapus).
- Tanpa token → **401**. Token wisatawan di API admin → **403** "Khusus Admin Utama".
  Penjaganya: middleware `admin` (`app/Http/Middleware/KhususAdmin.php`) dan `wisatawan`
  (`KhususWisatawan.php`).
- Halaman admin menyimpan token di `sessionStorage` (hanya tab itu). Kalau server menjawab
  401/403, halaman kembali ke layar login.
- Tes otomatis: `php artisan test --filter=KunciAdminTest` (database SQLite sementara,
  Supabase tidak disentuh).

### 2.2 Dibuka dari HP, admin hanya dari laptop server

- Flutter: `ApiClient.alamatDasar` otomatis = `http://<host yang membuka aplikasi>:8000/api`
  (`Uri.base.host`). Laptop `localhost:8080` → `localhost:8000`; HP `192.168.1.5:8080` →
  `192.168.1.5:8000`. `--dart-define=API_URL=...` tetap bisa dipakai untuk mengganti manual.
- File admin dipindah ke **`backend-eksplore/resources/admin/index.html`** (bukan `public/`),
  karena file di `public/` dikirim langsung tanpa Laravel. Disajikan oleh `routes/web.php`
  di `/admin` dan `/admin/index.html` (alamat lama tetap jalan).
- Penjaga `server` (`app/Http/Middleware/HanyaDariServer.php`): halaman admin, `POST /api/admin/masuk`,
  dan semua API admin hanya dari `127.0.0.1` / `::1` (dicek dari `REMOTE_ADDR`, header
  `X-Forwarded-For` diabaikan). Perangkat lain → **403** "Halaman admin hanya bisa dibuka dari
  komputer server." Penjaga ini berjalan sebelum token dan sebelum data dicari.
  Di laptop pun, admin harus dibuka lewat `localhost`/`127.0.0.1`, bukan lewat IP Wi-Fi laptop.
- CORS (`config/cors.php`): hanya `localhost`, `127.0.0.1`, `[::1]`, dan alamat jaringan lokal
  (`192.168.x.x`, `10.x.x.x`, `172.16–31.x.x`), port berapa pun.
- Menjalankan untuk HP: `php artisan serve --host=0.0.0.0 --port=8000` dan
  `flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080`, lalu buka
  `http://<IP laptop>:8080` di HP.
- Tes: `php artisan test --filter=AksesDariServerTest`, `flutter test test/alamat_api_test.dart`.

Aturan akun (`AkunController`):
- Kata sandi minimal 8 karakter, disimpan sebagai hash bcrypt (kolom `password`).
  Pengguna contoh lama (Sarah, Budi, Ivana, Aurel, Kevin) diberi kata sandi
  contoh **`jelajah123`** oleh migration.
- Email disimpan huruf kecil dan tidak boleh kembar. No. HP dirapikan dulu
  (`+62 812-3456-7890` = `081234567890`) dan tidak boleh dipakai akun lain.
  Login dengan no. HP hanya bisa kalau nomornya dipakai **satu** akun saja
  (Sarah & Budi di data contoh memakai nomor yang sama → harus pakai email).
- Pesan "email/kata sandi salah" sengaja sama, supaya orang lain tidak bisa
  menebak email yang terdaftar. Status Diblokir baru diberitahukan setelah
  kata sandinya benar.
- Admin mengubah status jadi **Diblokir** atau menghapus pengguna → semua
  token pengguna itu dihapus, sehingga aplikasinya langsung keluar.
- Semua pesan error berbahasa Indonesia.

Aturan pemesanan (`PesananSayaController`, Langkah 7 Bagian A):
- **Total dihitung server**: `hargaSatuan × jumlah − diskon + biayaAdmin`.
  hargaSatuan = `destinasi.harga`; diskon = persen promo × (hargaSatuan × jumlah),
  dibulatkan ke bawah (biaya admin tidak didiskon); biayaAdmin = `pembayaran.biaya`.
  Angka harga/total yang dikirim aplikasi diabaikan.
- Destinasi harus **Aktif**, metode harus **aktif**, 1–20 orang, tanggal hari ini
  sampai 180 hari ke depan (zona waktu Asia/Jakarta).
- Promo (huruf besar/kecil & spasi diabaikan) harus: ada, `aktif`, `berlaku` belum
  lewat (kosong = tanpa batas), `terpakai < kuota` (kuota 0 = habis). Saat pesanan
  dibuat, `terpakai` +1 di dalam transaksi yang mengunci baris promo, jadi kuota
  terakhir tidak bisa terpakai dua kali. Kolom `untuk` hanya keterangan (tidak dicek).
- Email pesanan = email akun (supaya "Jumlah Pesanan" di menu Pengguna admin cocok);
  nama & hp dari isian Booking. `tglKunjung` diisi teks Indonesia ("20 November 2026").
- Kode booking: `#EXP-<tahun>-<6 angka acak>`, dijamin tidak kembar.
- **Milik saya** (Bagian B) = `pengguna_id` sama dengan pemilik token, ATAU pesanan lama
  (`pengguna_id` kosong, dari seeder/admin) yang emailnya sama dengan email akun.
  Jadi Sarah juga melihat #EXP-2025-0517 dari data contoh.
- Alur status: Menunggu Pembayaran →(aplikasi: Saya sudah bayar)→ Menunggu Konfirmasi
  →(admin: Konfirmasi)→ Dikonfirmasi →(admin: Tandai Selesai)→ Selesai. Admin juga bisa
  Tolak/Batalkan → Dibatalkan. Tombol admin tidak diubah (memakai `PATCH /api/pemesanan/{id}`).
- **E-tiket** (Bagian C) hanya diberikan server untuk status Dikonfirmasi (berlaku) dan
  Selesai (sudah dipakai). Aplikasi selalu mengambilnya baru dari server, jadi pesanan yang
  dibatalkan tidak pernah menampilkan e-tiket. QR berisi `EXPLORE-INDONESIA|<kode>|<id>`
  (QR DEMO, bukan tiket resmi).
- **Ulasan** (Bagian C): nama = nama akun, destinasi = destinasi pesanan, tanggal = hari ini.
  Status awal **Disembunyikan** (sesuai judul menu admin "Moderasi ulasan wisatawan sebelum
  tampil di aplikasi"); admin menekan **Tampilkan** → muncul di Detail Wisata & jumlah ulasan
  bertambah. Pesanan Saya membawa `ulasan` (rating, komentar, tanggal, status) supaya aplikasi
  tahu pesanan sudah diulas.

Aturan favorit (`FavoritController`): id pengguna selalu diambil dari **token**,
jadi pengguna hanya bisa melihat/mengubah favoritnya sendiri. Tabel `favorit`
memakai **id** (bukan nama) dan *foreign key*: favorit ikut terhapus kalau
pengguna atau destinasinya dihapus. `FavoritSeeder` memberi Sarah favorit
contoh Raja Ampat & Bromo.

`GET /api/destinasi` juga mengirim **`jumlahUlasan`**: banyaknya ulasan
berstatus Tampil, dihitung dari tabel `ulasan`. Ini **bukan kolom tabel**,
jadi admin tidak terpengaruh.

Catatan tabel:
- Tabel saling terhubung lewat **nama destinasi** (teks), bukan id. Mengganti
  nama destinasi di admin **tidak** ikut mengganti nama di tabel lain.
- Kolom tambahan `destinasi` (huruf tebal di atas) ditambahkan untuk Flutter;
  semuanya boleh kosong. `foto` untuk sekarang berisi **nama file** di
  `explore-indonesia/assets/images/contoh/` (mis. `bromo.jpg`); unggah foto
  dibuat nanti.
- `DestinasiSeeder` aman dijalankan ulang: destinasi yang sudah ada tidak
  ditimpa, hanya kolom tambahan yang masih kosong yang diisi.

## 3. Cara Flutter memanggil API

| File | Tugas |
|---|---|
| `lib/data/api_client.dart` | `ApiClient.ambil` (GET), `kirim` (POST), `ubah` (PUT). `ApiClient.token` ikut dikirim sebagai `Authorization: Bearer`. Error diubah jadi `ApiException` dengan pesan yang bisa ditampilkan (422 → pesan isian pertama dari Laravel, 401 → sesi berakhir, 429 → tunggu 1 menit). Alamat bawaan `http://127.0.0.1:8000/api`, bisa diganti dengan `--dart-define=API_URL=...` |
| `lib/data/sumber_wisata.dart` | `SumberWisataApi`: daftar wisata (hanya status **Aktif**, diingat 30 detik) + `ambilPelengkap()` (ulasan/aktivitas/kuliner, selalu diambil baru). `SumberWisataLokal`: data contoh untuk tes. `cocokkanWisataLokal(nama)` mencari pasangan di data contoh |
| `lib/data/wisata_repository.dart` | `WisataRepository.sumber` menentukan sumber data. Halaman tidak berubah cara pakainya |
| `lib/data/sumber_metode_pembayaran.dart` | `SumberMetodeApi` (GET /api/pembayaran, hanya `aktif`) dan `SumberMetodeLokal`. `metodeDariApi()` menerjemahkan baris tabel |
| `lib/data/notifikasi_repository.dart` | `muatPengumuman()` mengambil GET /api/notifikasi dan menggabungkannya dengan notifikasi lokal |
| `lib/data/auth_repository.dart` | `AuthRepository.pakaiApi` (true di aplikasi). Login menyimpan token; kalau **Ingat saya** dicentang, token + data pengguna disimpan di browser (`sesi_token_v1`, `sesi_pengguna`) sehingga tetap masuk setelah dibuka ulang. Saat dibuka ulang, `segarkanProfil()` menanyakan GET /akun/profil: token ditolak → dikeluarkan dan diarahkan ke Login; server mati → tetap memakai data tersimpan |
| `lib/data/favorit_repository.dart` | `FavoritRepository.pakaiApi` (true di aplikasi). Favorit diambil dari server di belakang layar saat tombol hati pertama kali tampil, lalu diingat sampai akun berganti. Hati langsung berubah saat ditekan, lalu dikirim ke server **berurutan**; kalau gagal, hati kembali seperti semula + pesan. Layar Favorit selalu mengambil daftar baru (terbaru di atas). Belum masuk → `AuthException(perluMasuk: true)` → halaman membuka Login |
| `lib/data/pesanan_server_repository.dart` | `PesananServerRepository.pakaiApi` (true di aplikasi). `hitung()`, `buat()`, `muatSemua()`, `ambil(id)`, `sudahBayar(id)`, `ambilETiket(id)`, `kirimUlasan(id)` ke `/akun/pemesanan`. Daftar diingat per akun (ganti akun → dilupakan). Model di `lib/models/pesanan_server.dart` (`DrafPesananServer`, `RincianHarga`, `PesananServer`) |
| `lib/models/*.dart` | `Wisata.dariDestinasiApi`, `Ulasan.dariApi`, `Aktivitas.dariApi`, `Kuliner.dariApi`, `Notifikasi.dariApi` menerjemahkan kolom Laravel |
| `test/flutter_test_config.dart` | Semua tes otomatis memakai data contoh (wisata, metode) dan tidak mengambil pengumuman, akun, favorit & pemesanan lokal (`pakaiApi = false`) → tes tidak butuh server |
| `test/wisata_api_test.dart`, `test/langkah234_api_test.dart`, `test/langkah5_akun_api_test.dart`, `test/langkah6_favorit_api_test.dart`, `test/langkah7a_pemesanan_api_test.dart`, `test/langkah7b_pesanan_saya_test.dart`, `test/langkah7c_etiket_ulasan_test.dart` | Tes API dengan server palsu (`MockClient`) |

Paket baru: **`http`** (buatan tim Dart). CORS sudah diperiksa: Laravel
mengizinkan Flutter web dari port mana pun (`Access-Control-Allow-Origin: *`).

## 4. Status per layar Flutter

| Layar | Sumber data sekarang | Status |
|---|---|---|
| Beranda | API `destinasi` (kategori masih data contoh) | ✅ Langkah 1 |
| Jelajah — daftar wisata | API `destinasi` | ✅ Langkah 1 |
| Jelajah — Kuliner (makanan khas) | data contoh `data_kuliner.dart` | ❌ belum ada tabel |
| Detail Wisata — info utama | API `destinasi` | ✅ Langkah 1 |
| Detail Wisata — ulasan, aktivitas, kuliner sekitar | API `/destinasi/{id}/pelengkap` | ✅ Langkah 2 |
| Detail Wisata — galeri, fasilitas, tiket | data contoh, dicocokkan lewat **nama** destinasi | ❌ belum ada tabel |
| Favorit (tombol hati, layar Favorit, angka di Profil) | API `/akun/favorit` (tabel `favorit`) + data wisata dari API | ✅ Langkah 6 |
| Login, Daftar, Edit Profil, Keluar | API `/akun/...` + token Sanctum. Foto profil masih di browser (tabel belum punya kolom foto) | ✅ Langkah 5 |
| Detail Wisata — harga & tombol Pesan Tiket | `destinasi.harga` per orang; semua destinasi Aktif bisa dipesan (harus login) | ✅ Langkah 7A |
| Booking | tanggal + **jumlah orang** (1–20); email = email akun; perkiraan harga | ✅ Langkah 7A |
| Konfirmasi | metode pembayaran aktif (API), kode promo, rincian & total dari server, tombol **Buat Pesanan** | ✅ Langkah 7A |
| Pesanan Dibuat (baru) | jawaban server: kode booking, status, rincian | ✅ Langkah 7A |
| Pesanan Dibuat | + tombol **Lihat Pesanan & Bayar** | ✅ Langkah 7B |
| Pesanan Saya (tab) | API `/akun/pemesanan`: tab Aktif (Menunggu Pembayaran/Konfirmasi, Dikonfirmasi) & Riwayat (Selesai, Dibatalkan, Gagal); tarik ke bawah / tombol segarkan | ✅ Langkah 7B |
| Detail Pesanan (server, baru) | status + 4 langkah, tombol **Saya sudah bayar**; saat Menunggu Konfirmasi memeriksa server tiap 15 detik | ✅ Langkah 7B |
| Profil — angka pesanan aktif & destinasi dikunjungi | API `/akun/pemesanan` | ✅ Langkah 7B |
| E-Tiket (server, baru) | API `/etiket`: kode booking besar + QR demo, Berlaku / Sudah digunakan | ✅ Langkah 7C |
| Detail Pesanan — Lihat E-Tiket & ulasan | tombol **Lihat E-Tiket** (Dikonfirmasi/Selesai); pesanan Selesai: **Tulis Ulasan** (bintang + komentar) atau "Ulasanmu" + status tinjauan | ✅ Langkah 7C |
| Metode Pembayaran | API `pembayaran` (yang aktif) | ✅ Langkah 3 |
| Notifikasi | notifikasi lokal (pesanan, pembayaran) + pengumuman dari API `notifikasi` | ✅ Langkah 4 |
| Tips | teks tetap `konten_tips.dart` | ❓ perlu keputusan |
| Splash, Onboarding, Ketentuan, Pusat Bantuan, Bahasa | teks tetap aplikasi | — tidak perlu API |

Tampilan **gagal memuat + tombol Coba Lagi** ada di Beranda, Jelajah,
Detail Wisata, Metode Pembayaran, Notifikasi, dan Favorit.

### 4.1 Aturan penerjemahan Langkah 2–4

| Data | Aturan |
|---|---|
| Ulasan | `nama` → nama penulis, `tanggal` → tanggal ulasan. Hanya status **Tampil** |
| Aktivitas | hanya status **Aktif**. Tabel belum punya foto & durasi → foto = foto destinasinya, durasi tidak ditampilkan. `harga` & `kuota` tampil di kartu ("Rp450.000 / orang • kuota 20", harga 0 = "Gratis") |
| Kuliner | hanya status **Aktif**. `jenis` → label, `hargaRata` → satu harga ("± Rp35.000 / orang"). Tabel belum punya foto, lokasi, jarak, deskripsi, menu → bagian itu disembunyikan di kartu |
| Metode pembayaran | hanya `aktif = true`. Jenis → kelompok: Virtual Account, QR Code (QRIS), E-Wallet. **Kartu Kredit belum ditampilkan** (belum ada layar bayarnya). Kode, singkatan, keterangan, awalan VA simulasi diambil dari data contoh yang namanya cocok (`BRI Virtual Account (BRIVA)` = `BRI Virtual Account`); metode baru diberi kode `metode_<id>` & awalan VA `8<id 3 digit>` otomatis. **"Bayar di Lokasi" tidak ditampilkan lagi** (keputusan kelompok); pesanan lama yang memakainya tetap bisa dibuka |
| Notifikasi | hanya tujuan **"Semua pengguna"** (tabel belum mencatat penerima, jadi "Pengguna tertentu" tidak bisa dipastikan untuk siapa). Tampil sebagai kategori Info, digabung dengan notifikasi lokal. id dibuat **negatif** (id server 2 → −2) supaya tidak bentrok dengan id lokal. Tanda "sudah dibaca" disimpan di browser per akun (`notifikasi_server_dibaca_v1`). Pengumuman tidak disimpan di browser: yang dihapus admin ikut hilang |
| Kesegaran data | daftar wisata & pengumuman diingat 30 detik; data pelengkap Detail & metode pembayaran selalu diambil baru; halaman Notifikasi selalu mengambil pengumuman baru saat dibuka |

## 5. Pemetaan kolom destinasi → model `Wisata`

| Laravel `destinasi` | Flutter `Wisata` | Catatan |
|---|---|---|
| id | id | |
| nama | nama | |
| provinsi | lokasi | |
| kategori (`Alam`/`Pantai`/`Kuliner`) | kategoriId (1/2/3) | dari `DataContoh.kategori` |
| subkategori (`Gunung`, …) | subkategoriId (11–15) | boleh kosong |
| alamat | alamat | |
| ringkasan | ringkasan | |
| deskripsi | deskripsi | |
| harga | hargaMulai | |
| jamBuka | jamOperasional | |
| latitude, longitude | latitude, longitude | kosong → 0; peta memakai alamat |
| rating | rating | |
| label (daftar) | label | |
| populer | populer | |
| foto (`bromo.jpg`) | fotoUtama (`assets/images/contoh/bromo.jpg`) | kosong → kotak abu-abu; `http…` dipakai apa adanya |
| status | — | hanya `Aktif` yang tampil |
| jumlahUlasan *(hitungan, bukan kolom)* | jumlahUlasan | banyaknya ulasan Tampil di tabel `ulasan` |
| *(tidak ada)* | dibuatPada | dari id (id besar = "Wisata Terbaru") |

Nama yang berbeda antara Supabase dan data contoh dicatat di
`_namaLain` (`sumber_wisata.dart`), saat ini: *Kepulauan Raja Ampat* = *Raja Ampat*.

## 6. Rencana langkah berikutnya

| No | Langkah | Tabel | Butuh backend baru? |
|---|---|---|---|
| 0 | Fondasi (`http`, `ApiClient`, CORS) | — | ✅ selesai |
| 1 | Beranda, Jelajah, Detail (info) | `destinasi` | ✅ selesai |
| 2 | Detail: ulasan (status Tampil), aktivitas, kuliner sekitar | `ulasan`, `aktivitas`, `kuliner` | ✅ selesai (alamat `/pelengkap` + `jumlahUlasan`) |
| 3 | Metode pembayaran (yang `aktif`) | `pembayaran` | ✅ selesai |
| 4 | Notifikasi umum dari admin | `notifikasi` | ✅ selesai |
| 5 | Akun: daftar, login, profil, keluar | `pengguna` | ✅ selesai (kolom `password`, alamat `/akun/...`, Sanctum) |
| 6 | Favorit | `favorit` (baru) | ✅ selesai (tabel + `/akun/favorit`) |
| 7A | Membuat pesanan (jumlah orang, metode, promo, total dari server) | `pemesanan` (+6 kolom), `promo`, `pembayaran` | ✅ selesai |
| 7B | "Saya sudah bayar", konfirmasi admin, Pesanan Saya dari API | `pemesanan` | ✅ selesai |
| 7C | E-tiket (Dikonfirmasi), ulasan setelah Selesai | `pemesanan`, `ulasan` (+2 kolom) | ✅ selesai |

Keputusan yang masih terbuka:
1. **Tips**: tampilkan artikel dari tabel `tips` (status Terbit), atau tetap brosur tetap?
2. ~~Tiket~~: **diputuskan** harga = `destinasi.harga` × jumlah orang (tanpa jenis Dewasa/Anak).
3. **Status pesanan**: Flutter `aktif` = admin `Menunggu Konfirmasi` atau `Dikonfirmasi`?
4. **Makanan khas** (Jelajah → Kuliner): buat tabel sendiri atau tetap data aplikasi?
5. **Foto aktivitas & kuliner**: tambah kolom `foto` (seperti destinasi)? Sekarang aktivitas memakai foto destinasinya, kuliner tanpa foto.
6. ~~Biaya admin~~: **diputuskan** ikut ditambahkan ke total (tidak kena diskon promo).
7. **Penerima notifikasi**: tambah kolom penerima (mis. email) supaya notifikasi "Pengguna tertentu" bisa dikirim ke orangnya.
8. **Lupa kata sandi**: perlu pengiriman email (belum ada). Sekarang tombolnya hanya menampilkan pesan.
9. **Foto profil**: tambah kolom foto + unggah ke server? Sekarang foto disimpan di browser saja.

## 7. Batasan yang diketahui

- Harga sudah seragam: kartu, Detail, Booking, dan total pesanan memakai `destinasi.harga`.
  Jenis tiket Dewasa/Anak (data contoh) tidak dipakai lagi di aplikasi; hanya tes lama.
- Promo contoh di admin (NUSANTARA30, DISKONPESONA) **sudah lewat tanggal berlaku** (2025).
  Untuk mencoba promo, ubah tanggal "Berlaku s/d" di admin.
- Destinasi yang **tidak ada di data contoh** (Nusa Penida, Pantai Sangihe,
  destinasi baru dari admin) tampil tanpa galeri dan fasilitas, tetapi **sudah bisa dipesan**.
- Pembayaran belum sungguhan: "Saya sudah bayar" hanya pernyataan pengguna; admin yang
  memeriksa lalu menekan Konfirmasi. Belum ada bukti transfer / payment gateway.
- Pesanan lama yang dulu dibuat di browser (sebelum Langkah 7) tidak tampil lagi di
  Pesanan Saya (yang tampil hanya pesanan dari server).
- Status berubah di aplikasi saat halaman dibuka/disegarkan (atau otomatis tiap 15 detik
  di Detail Pesanan selama Menunggu Konfirmasi). Belum ada notifikasi push.
- `destinasi.rating` diisi admin, **tidak** dihitung dari tabel ulasan.
  Jadi rating bisa berbeda dengan rata-rata ulasan yang tampil.
- Ulasan contoh lama tidak punya akun penulis (`pengguna_id` kosong). Ulasan baru dari aplikasi punya.
- `destinasi.rating` tetap diisi admin (tidak dihitung ulang dari ulasan baru).
- Layar lama berbasis browser (pembayaran simulasi, e-tiket & refund lokal, jenis tiket Dewasa/Anak)
  masih ada di kode untuk tes lama, tetapi tidak dipakai aplikasi lagi. Bisa dihapus bersama tesnya.
- Favorit lama yang dulu disimpan di browser (sebelum Langkah 6) **tidak dipindahkan** ke server
  (sebagian memakai nomor id lama yang sekarang menunjuk destinasi lain). Tandai ulang dengan tombol hati.
- Favorit untuk destinasi yang diubah admin menjadi Draf tetap tersimpan, tetapi tidak tampil di
  layar Favorit. Angka favorit di Profil tetap menghitungnya, jadi angkanya bisa lebih besar
  daripada jumlah kartu. Kalau destinasinya diaktifkan lagi, kartunya muncul kembali.
- Admin belum punya fitur "lupa kata sandi" di halaman web. Kata sandi diganti lewat
  `php artisan admin:buat` di komputer server.
- Server masih memakai `http://` (bukan `https://`). Kalau nanti dipasang di internet,
  wajib pakai HTTPS supaya kata sandi dan token tidak bisa diintip di jaringan.
- Data di browser (pesanan, favorit, notifikasi, foto profil) dikelompokkan per
  **id pengguna**. Sarah (id 1) sama di data contoh dan Supabase, jadi datanya
  tetap. Akun lain yang dulu dibuat lokal (id ≥ 1000) tidak bisa login lagi:
  daftar ulang lewat aplikasi.
- Kata sandi contoh `jelajah123` dan petunjuknya di halaman Login hanya untuk
  latihan; hapus sebelum dipakai sungguhan.
- Kategori & subkategori masih tetap di aplikasi (belum ada tabelnya).

## 8. Cara menjalankan & mengetes

```bash
# Backend (terminal 1)
cd backend-eksplore
php artisan serve                 # http://127.0.0.1:8000

# Flutter (terminal 2)
cd explore-indonesia
flutter run -d chrome             # memakai http://127.0.0.1:8000/api
# alamat server lain:
flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:8001/api

# Tes Flutter (tidak butuh server)
flutter analyze
flutter test
```

## 9. Bandingkan Destinasi

- Buka tab Jelajah, lalu tekan **Bandingkan Destinasi**.
- Centang tepat dua destinasi pada daftar. Pilihan tetap tersimpan saat pencarian atau filter berubah.
- Tekan **Lihat Perbandingan** untuk melihat foto, harga tiket per orang, lokasi, kategori, rating, jumlah ulasan, jam buka, alamat, dan ringkasan berdampingan.
- Harga yang lebih rendah ditandai dengan teks; harga yang sama tidak diberi penanda pemenang.
- **Lihat Detail** membuka halaman destinasi yang sudah ada, sehingga pemesanan tetap mengikuti alur semula.
- Hapus pilihan lewat tombol silang atau centang; **Batal** mengosongkan pilihan. Pilihan tidak disimpan setelah halaman dibuat ulang atau browser di-refresh.
- Informasi kosong ditampilkan sebagai **Belum tersedia**. Perbandingan memakai data saat destinasi dipilih; harga terbaru diperiksa kembali di detail dan saat memesan.
- Kategori Kuliner berisi makanan khas, sehingga tidak menyediakan pilihan perbandingan destinasi.
- Tidak menambah tabel, endpoint API, atau paket baru. Bahasa Indonesia/English dan mata uang mengikuti preferensi aplikasi.

Tes fitur dan regresi Jelajah:

```bash
flutter test test/bandingkan_destinasi_test.dart test/beranda_jelajah_test.dart
```
