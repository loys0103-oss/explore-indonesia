# Integrasi Flutter ↔ Laravel — Explore Indonesia

> **Status dokumen:** sesuai kondisi kode per **16 Nov 2026** (Langkah 0–4 selesai).
> Dokumen versi sebelumnya berisi *rancangan* tabel berbahasa Inggris
> (`destinations`, `bookings`, …). Rancangan itu **tidak dipakai**: tabel
> yang benar-benar dibuat mengikuti data admin (`DATA_AWAL` di
> `backend-eksplore/public/admin/index.html`), lihat §2.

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
 (public/admin)  │  http://127.0.0.1:8000/api   │      schema "laravel"
 Flutter    ───► │                              │
 (Chrome)        └──────────────────────────────┘
```

- **Satu backend** untuk admin dan aplikasi Flutter.
- Nama tabel & kolom **mengikuti `DATA_AWAL` di file admin** (bahasa
  Indonesia, beberapa memakai huruf besar di tengah, mis. `jamBuka`,
  `hargaRata`, `tglPesan`). Flutter yang menyesuaikan, bukan sebaliknya.
- Hanya ada satu jenis admin (Admin Utama). API **belum** dikunci dengan
  login (lihat §7).

## 2. Backend Laravel yang sudah ada

Semua tabel ada di schema `laravel` Supabase. Setiap tabel punya alamat:
`GET /api/{tabel}`, `GET /api/{tabel}/{id}`, `POST /api/{tabel}`,
`PUT/PATCH /api/{tabel}/{id}`, `DELETE /api/{tabel}/{id}`.

| Tabel | Kolom | Dipakai admin | Dipakai Flutter |
|---|---|---|---|
| `destinasi` | nama, provinsi, kategori, harga, rating, status, populer, deskripsi, alamat, **ringkasan, jamBuka, latitude, longitude, label, subkategori, foto** | ✅ | ✅ Beranda, Jelajah, Detail, Favorit |
| `aktivitas` | nama, destinasi *(nama)*, harga, kuota, status, deskripsi | ✅ | ✅ Detail (status Aktif) |
| `kuliner` | nama, destinasi *(nama)*, jenis, hargaRata, jamBuka, rating, status | ✅ | ✅ Detail (status Aktif) |
| `tips` | judul, kategori, ringkasan, status | ✅ | ❓ perlu keputusan (§6) |
| `pembayaran` | nama, jenis, biaya, aktif | ✅ | ✅ Metode Pembayaran (yang aktif) |
| `promo` | kode, diskon, untuk, berlaku, kuota, terpakai, aktif | ✅ | — (fitur belum ada di Flutter) |
| `pengguna` | nama, email, hp, bergabung, status *(belum ada password)* | ✅ | ⏳ Langkah 5 |
| `pemesanan` | kode, nama, email, hp, destinasi *(nama)*, tglPesan, tglKunjung, jumlah, total, metode, status | ✅ | ⏳ Langkah 7 |
| `ulasan` | nama, destinasi *(nama)*, rating, komentar, tanggal, status | ✅ | ✅ Detail (status Tampil) + jumlah ulasan |
| `notifikasi` | judul, pesan, tujuan, tanggal | ✅ | ✅ Notifikasi (tujuan "Semua pengguna") |

Alamat tambahan:

| Alamat | Isi | Dipakai oleh |
|---|---|---|
| `GET /api/admin/semua` | kesepuluh tabel sekaligus (±2,6 detik) | admin saat dibuka |
| `GET /api/destinasi/{id}/pelengkap` | `{ulasan: [status Tampil, terbaru dulu], aktivitas: [status Aktif], kuliner: [status Aktif]}` untuk satu destinasi | Flutter, halaman Detail Wisata |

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
| `lib/data/api_client.dart` | `ApiClient.ambil('/destinasi')`: kirim GET, ubah error jadi `ApiException` dengan pesan yang bisa ditampilkan. Alamat bawaan `http://127.0.0.1:8000/api`, bisa diganti dengan `--dart-define=API_URL=...` |
| `lib/data/sumber_wisata.dart` | `SumberWisataApi`: daftar wisata (hanya status **Aktif**, diingat 30 detik) + `ambilPelengkap()` (ulasan/aktivitas/kuliner, selalu diambil baru). `SumberWisataLokal`: data contoh untuk tes. `cocokkanWisataLokal(nama)` mencari pasangan di data contoh |
| `lib/data/wisata_repository.dart` | `WisataRepository.sumber` menentukan sumber data. Halaman tidak berubah cara pakainya |
| `lib/data/sumber_metode_pembayaran.dart` | `SumberMetodeApi` (GET /api/pembayaran, hanya `aktif`) dan `SumberMetodeLokal`. `metodeDariApi()` menerjemahkan baris tabel |
| `lib/data/notifikasi_repository.dart` | `muatPengumuman()` mengambil GET /api/notifikasi dan menggabungkannya dengan notifikasi lokal |
| `lib/models/*.dart` | `Wisata.dariDestinasiApi`, `Ulasan.dariApi`, `Aktivitas.dariApi`, `Kuliner.dariApi`, `Notifikasi.dariApi` menerjemahkan kolom Laravel |
| `test/flutter_test_config.dart` | Semua tes otomatis memakai data contoh (wisata, metode) dan tidak mengambil pengumuman → tes tidak butuh server |
| `test/wisata_api_test.dart`, `test/langkah234_api_test.dart` | Tes API dengan server palsu (`MockClient`) |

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
| Favorit | daftar id di browser + data wisata dari API | ⚠️ sebagian |
| Login, Daftar, Edit Profil | akun contoh + akun lokal di browser | ⏳ Langkah 5 |
| Booking, Konfirmasi, Pesanan, Detail Pesanan, Status Pembayaran, E-Tiket | browser (localStorage) | ⏳ Langkah 7 |
| Metode Pembayaran | API `pembayaran` (yang aktif) | ✅ Langkah 3 |
| Notifikasi | notifikasi lokal (pesanan, pembayaran) + pengumuman dari API `notifikasi` | ✅ Langkah 4 |
| Tips | teks tetap `konten_tips.dart` | ❓ perlu keputusan |
| Splash, Onboarding, Ketentuan, Pusat Bantuan, Bahasa | teks tetap aplikasi | — tidak perlu API |

Tampilan **gagal memuat + tombol Coba Lagi** ada di Beranda, Jelajah,
Detail Wisata, Metode Pembayaran, dan Notifikasi.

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
| 5 | Akun: daftar, login, profil | `pengguna` | **ya**: password + login (Sanctum) |
| 6 | Favorit | tabel baru | **ya** |
| 7 | Pemesanan, pembayaran, e-tiket | `pemesanan` + tabel tiket baru | **ya**; status pesanan perlu diselaraskan |

Keputusan yang masih terbuka:
1. **Tips**: tampilkan artikel dari tabel `tips` (status Terbit), atau tetap brosur tetap?
2. **Tiket**: buat tabel tiket per destinasi (Dewasa/Anak/Mancanegara)?
3. **Status pesanan**: Flutter `aktif` = admin `Menunggu Konfirmasi` atau `Dikonfirmasi`?
4. **Makanan khas** (Jelajah → Kuliner): buat tabel sendiri atau tetap data aplikasi?
5. **Foto aktivitas & kuliner**: tambah kolom `foto` (seperti destinasi)? Sekarang aktivitas memakai foto destinasinya, kuliner tanpa foto.
6. **Biaya admin metode pembayaran** (`pembayaran.biaya`): sudah ada di API tetapi **belum dipakai** di total tagihan. Diputuskan bersama Langkah 7.
7. **Penerima notifikasi**: tambah kolom penerima (mis. email) supaya notifikasi "Pengguna tertentu" bisa dikirim ke orangnya.

## 7. Batasan yang diketahui

- **Harga belum seragam**: kartu memakai `destinasi.harga` dari Supabase
  (mis. Bromo Rp 350.000), tetapi harga tiket di Detail/Booking masih dari
  data contoh (Bromo dewasa Rp 75.000). Selesai setelah tabel tiket dibuat.
- Destinasi yang **tidak ada di data contoh** (Nusa Penida, Pantai Sangihe,
  destinasi baru dari admin) tampil tanpa galeri, fasilitas, dan tiket,
  sehingga **belum bisa dipesan** (ulasan, aktivitas, kuliner sudah dari API).
- `destinasi.rating` diisi admin, **tidak** dihitung dari tabel ulasan.
  Jadi rating bisa berbeda dengan rata-rata ulasan yang tampil.
- Tabel ulasan belum mencatat akun penulis; ulasan belum bisa ditulis dari aplikasi.
- Favorit lama yang disimpan di browser memakai nomor id lama. Untuk id
  6–10 nomornya sekarang menunjuk destinasi lain. Favorit baru tidak terpengaruh.
- API belum dikunci login: siapa pun yang tahu alamatnya bisa mengubah data.
  Harus dikunci sebelum aplikasi dipakai orang lain.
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
