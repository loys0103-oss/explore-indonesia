# Persiapan Integrasi Backend Laravel — Explore Indonesia

> **Status dokumen:** RANCANGAN untuk diperiksa (belum disetujui).
> **Status server:** BELUM ADA. Aplikasi Flutter saat ini **tidak terhubung**
> ke server mana pun. Semua data berasal dari data contoh dan penyimpanan
> browser (localStorage). Tidak ada migrasi, endpoint, atau kode backend yang
> dibuat dalam tahap ini.
>
> Kondisi kode saat dokumen ditulis: `flutter analyze` → *No issues found*,
> `flutter test` → *116 tests passed*.

Daftar isi

1. [Arsitektur Flutter saat ini](#1-arsitektur-flutter-saat-ini)
2. [Rancangan database](#2-rancangan-database)
3. [Rancangan relasi tabel](#3-rancangan-relasi-tabel)
4. [Daftar kebutuhan API](#4-daftar-kebutuhan-api)
5. [Pemetaan model Flutter ke tabel Laravel](#5-pemetaan-model-flutter-ke-tabel-laravel)
6. [Rencana integrasi frontend & backend](#6-rencana-integrasi-frontend--backend)
7. [Fitur yang masih simulasi](#7-fitur-yang-masih-simulasi)
8. [Ketergantungan payment gateway & notifikasi](#8-ketergantungan-payment-gateway--notifikasi)
9. [Keputusan yang perlu disetujui](#9-keputusan-yang-perlu-disetujui)

---

## 1. Arsitektur Flutter saat ini

### 1.1 Lapisan

```
lib/
├── screens/   Halaman (UI). Memanggil repository, TIDAK membaca data contoh.
├── widgets/   Komponen tampilan bersama.
├── data/      Repository + penyimpanan lokal + data contoh (pengganti server).
├── models/    Bentuk data (sudah punya fromJson untuk respons API).
├── utils/     Format, bahasa (tr), validator, teks notifikasi.
└── theme/     Warna, huruf, ukuran.
```

Alur data: **UI → Repository → (sekarang) data contoh + localStorage**.
Rencananya: **UI → Repository → API Laravel**, tanpa mengubah UI.

### 1.2 Repository yang ada

| Repository | Bentuk | Sumber data sekarang | Method publik utama |
|---|---|---|---|
| `AuthRepository` | singleton, ChangeNotifier | akun contoh + `akun_lokal_v1` (hash PBKDF2) | `masuk`, `daftar`, `keluar`, `pulihkanSesi`, `perbaruiProfil`, `simpanFoto`, `hapusFoto` |
| `WisataRepository` | class biasa | `DataContoh`, `DataContohDetail` | `cari`, `ambilPopuler`, `ambilTerbaru`, `ambilSorotan`, `ambilDetail`, `ambilDetailLengkap`, `ambilSemuaKategori`, `ambilSubkategori`, `ambilDaftarLokasi`, `ambilPintasanKategori` |
| `PemesananRepository` | singleton, ChangeNotifier | `data_pemesanan_v1` | `buatPemesanan`, `pesananSaya/Aktif/Riwayat`, `ambilPemesanan`, `batalkan`, `buatPembayaran`, `pembayaranTerakhir`, `periksaStatus`, `ambilETiket`, `ambilRefund`, `ambilMetodePembayaran`, **`simulasikanHasil`**, **`simulasikanKonfirmasiPetugas`** |
| `FavoritRepository` | singleton, ChangeNotifier | `favorit_<userId>` | `apakahFavorit`, `ubah`, `ambilDaftar`, `jumlah` |
| `NotifikasiRepository` | singleton, ChangeNotifier | `notifikasi_v1` | `milikSaya`, `jumlahBelumDibaca`, `tambah`, `tandaiDibaca`, `tandaiSemuaDibaca`, `gabungkanDariServer` (disiapkan, belum dipanggil) |
| `KulinerRepository` | class biasa | `DataKuliner` | `cari` |
| `PreferensiRepository` | singleton, ChangeNotifier | `pref_bahasa`, `pref_mata_uang` | `bahasa`, `mataUang`, `simpan` — **tetap lokal** (pengaturan perangkat) |

Setiap method yang nanti memanggil server sudah ditandai `// TODO: ganti dengan API Laravel`.

### 1.3 Penyimpanan lokal (`PenyimpananLokal`, shared_preferences → localStorage)

| Kunci | Isi | Setelah API tersedia |
|---|---|---|
| `onboarding_selesai` | penanda onboarding sudah dilihat | **tetap lokal** |
| `pref_bahasa`, `pref_mata_uang` | pilihan tampilan | **tetap lokal** (opsional disinkronkan ke profil) |
| `sesi_pengguna` | data pengguna "Ingat saya" | diganti mekanisme sesi/token (lihat §6.4) |
| `akun_lokal_v1` | akun yang didaftarkan di perangkat (hash kata sandi) | **dihapus dari alur**; akun di server |
| `profil_<id>`, `foto_profil_<id>` | perubahan profil & foto | pindah ke server |
| `favorit_<id>` | id wisata favorit | pindah ke server |
| `data_pemesanan_v1` | pesanan, pembayaran, e-tiket, refund | pindah ke server |
| `notifikasi_v1` | notifikasi lokal | pindah ke server |

### 1.4 Hasil pemeriksaan kesiapan (bagian D)

| Syarat | Status | Catatan |
|---|---|---|
| UI tidak bergantung langsung pada penyimpanan lokal | ✅ hampir | Hanya `splash_screen`, `onboarding_screen`, `pengaturan_akun_screen` yang memakai `PenyimpananLokal`, dan hanya untuk penanda onboarding (pengaturan perangkat, memang lokal). Tidak ada halaman yang membaca data contoh langsung. |
| Repository punya abstraksi (bisa diganti lokal ↔ API) | ❌ belum | Repository berupa class konkret/singleton tanpa `abstract class`. Perlu dibuat antarmuka + dua implementasi (lihat §6.2). |
| Method repository asinkron | ⚠️ sebagian | Beberapa method dipanggil **sinkron** di `build()`: `pesananSaya`, `pesananAktif/Riwayat`, `ambilPemesanan`, `pembayaranTerakhir`, `ambilETiket`, `ambilRefund`, `milikSaya`, `jumlahBelumDibaca`, `apakahFavorit`, `jumlah`. API selalu asinkron → perlu lapisan *cache* yang diisi dari API lalu memberi tahu UI (`notifyListeners`). |
| Model dapat serialisasi JSON | ✅ sebagian besar | Semua model data punya `fromJson`. `MetodePembayaran` **belum** punya `fromJson`. Body request: `Pemesanan.toJson()` (sengaja tanpa total), `DetailPemesanan.toJson()`. `keJsonLokal()` khusus penyimpanan lokal. |
| Status booking konsisten | ✅ | Satu sumber: `models/status.dart` (`StatusPemesanan`: `menunggu_pembayaran`, `aktif`, `selesai`, `dibatalkan`, `gagal`), kode string siap dipetakan ke enum database. |
| Status pembayaran konsisten | ✅ | `StatusPembayaran`: `menunggu`, `berhasil`, `gagal`, `kedaluwarsa`. Aturan: "Lunas" hanya jika `berhasil`. |
| Loading / error / empty state | ⚠️ sebagian | Empty state & loading ada di semua daftar. **Tampilan error jaringan + tombol coba lagi** belum ada di: Detail Wisata, Metode Pembayaran, Jelajah, Favorit, Detail Pesanan (lokasi). Beranda, Login, Daftar, Konfirmasi, Status Pembayaran, Edit Profil sudah menangani error. |
| Token autentikasi aman | ❌ belum ada | Belum ada HTTP client maupun penyimpanan token (lihat §6.4). |
| Logika yang seharusnya di server | ⚠️ masih di aplikasi | Hitung ulang harga, kode booking, nomor VA, status otomatis Selesai/Gagal, aturan pembatalan, penerbitan e-tiket, pembuatan refund, pembuatan notifikasi, pengingat kunjungan. Saat integrasi, semua ini **pindah ke Laravel**; aplikasi hanya menampilkan hasil. |

---

## 2. Rancangan database

> Konvensi usulan: nama tabel & kolom bahasa Inggris (gaya Laravel), `id`
> BIGINT auto increment, `created_at`/`updated_at` (timestamps). Uang dalam
> **Rupiah, BIGINT** (tanpa desimal). Kolom terjemahan memakai akhiran `_en`
> (sudah dibaca Flutter, lihat §5). Semua ini **usulan**, perlu disetujui.

### 2.1 Tabel yang diminta

**users**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| name | varchar(100) | |
| email | varchar unique | login |
| phone | varchar(20) unique | login alternatif (email **atau** telepon) |
| password | varchar | hash Laravel (bcrypt/argon), bukan teks asli |
| photo_path | varchar null | foto profil (storage) |
| role | enum(`customer`,`staff`,`admin`) | `staff` = petugas loket (konfirmasi bayar di lokasi, pindai e-tiket) |
| email_verified_at | timestamp null | |
| remember_token, timestamps | | bawaan Laravel |

**destination_categories** (kategori + subkategori dalam satu tabel)
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| parent_id | bigint null FK → destination_categories.id | null = kategori utama (Alam, Pantai, Kuliner); terisi = subkategori (Gunung, Danau, …) |
| name, name_en | varchar | |
| slug | varchar unique | dipakai Flutter untuk ikon (`alam`, `pantai`, `kuliner`, …) |

**destinations**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| category_id | FK → destination_categories.id | |
| subcategory_id | FK null → destination_categories.id | |
| name | varchar | |
| province | varchar | Flutter: `lokasi` |
| address | text | |
| summary, summary_en | varchar | |
| description, description_en | text | |
| opening_hours | varchar | |
| latitude, longitude | decimal(10,7) | |
| main_photo | varchar | |
| labels | json | tema, misal `["Bahari","UNESCO"]` (alternatif: tabel `tags`) |
| is_popular | boolean | |
| rating_avg, review_count | decimal(2,1), int | **cache** dari `reviews` (diperbarui server) |
| price_from | bigint | **cache** harga tiket termurah |
| is_active, timestamps | | |

**tickets**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| destination_id | FK → destinations.id | |
| type | varchar | `Dewasa`, `Anak-anak`, `Wisatawan Mancanegara` (Flutter menerjemahkan nama tetap ini) |
| description, description_en | varchar | misal "Usia 12 tahun ke atas" |
| price | bigint | |
| max_per_booking | smallint default 10 | |
| is_active | boolean | |

**bookings**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| booking_code | varchar unique | dibuat server (sekarang `EXP-<tahun>-<5 digit>`) |
| user_id | FK → users.id | |
| destination_id | FK → destinations.id | |
| visit_date | date | tidak boleh masa lalu (validasi server) |
| booker_name, booker_email, booker_phone | varchar | data pemesan saat itu (boleh beda dari profil) |
| subtotal | bigint | jumlah `booking_details.subtotal` |
| service_fee | bigint default 0 | |
| promo_code_id | FK null → promo_codes.id | |
| discount_amount | bigint default 0 | |
| total_amount | bigint | **dihitung server** = subtotal + service_fee − discount |
| status | enum(`menunggu_pembayaran`,`aktif`,`selesai`,`dibatalkan`,`gagal`) | sama dengan `StatusPemesanan` |
| cancelled_at | timestamp null | |
| cancel_reason | varchar null | |
| timestamps | | |

**booking_details**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| booking_id | FK → bookings.id (cascade) | |
| ticket_id | FK → tickets.id | |
| ticket_type | varchar | **salinan** jenis tiket saat dipesan (riwayat tidak berubah) |
| quantity | smallint | ≥ 1, ≤ max_per_booking |
| unit_price | bigint | **salinan** harga saat dipesan |
| subtotal | bigint | quantity × unit_price |

**payments** (satu booking boleh beberapa percobaan bayar)
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| booking_id | FK → bookings.id | |
| payment_method_code | FK → payment_methods.code | |
| amount | bigint | = bookings.total_amount saat dibuat |
| status | enum(`menunggu`,`berhasil`,`gagal`,`kedaluwarsa`) | sama dengan `StatusPembayaran` |
| va_number | varchar null | **dari payment gateway** |
| qr_string / payment_url | text null | QRIS / tautan e-wallet dari gateway |
| expires_at | timestamp | batas bayar |
| paid_at | timestamp null | terisi hanya jika `berhasil` |
| gateway_reference | varchar null unique | id transaksi di gateway |
| gateway_payload | json null | jawaban mentah gateway (audit) |
| confirmed_by | FK null → users.id | petugas yang mengonfirmasi bayar di lokasi |
| timestamps | | |

**e_tickets**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| booking_id | FK unique → bookings.id | satu e-tiket per booking |
| qr_token | varchar unique | token acak/bertanda tangan yang divalidasi server saat dipindai (pengganti QR DEMO) |
| status | enum(`belum_digunakan`,`sudah_digunakan`,`hangus`) | sama dengan `StatusTiket` |
| issued_at | timestamp | diterbitkan setelah payment `berhasil` |
| used_at | timestamp null | |
| scanned_by | FK null → users.id | |

**favorites**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| user_id | FK → users.id (cascade) | |
| destination_id | FK → destinations.id (cascade) | |
| created_at | timestamp | |
| | UNIQUE(user_id, destination_id) | cegah dobel |

**notifications** — dua pilihan (perlu keputusan, §9)
- **A. Tabel bawaan Laravel** (`php artisan notifications:table`): `id` uuid, `type`, `notifiable_type`, `notifiable_id`, `data` json, `read_at`. Isi `data` = `{kode, kategori, data, booking_id}` — **cocok dengan model Flutter** yang menyusun teks dari `kode` + `data`.
- **B. Tabel khusus**: `id`, `user_id` FK, `category`, `code`, `data` json, `booking_id` FK null, `read_at`, `created_at`.

**reviews**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| user_id | FK → users.id | |
| destination_id | FK → destinations.id | |
| booking_id | FK null → bookings.id | opsional: hanya pengunjung dengan booking `selesai` |
| rating | tinyint 1–5 | |
| comment | text | tulisan asli pengguna (tidak diterjemahkan) |
| timestamps | | |
| | UNIQUE(user_id, booking_id) | satu ulasan per kunjungan (usulan) |

**refunds**
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| booking_id | FK → bookings.id | |
| payment_id | FK → payments.id | pembayaran lunas yang dikembalikan |
| amount | bigint | |
| status | enum(`diajukan`,`diproses`,`selesai`,`ditolak`) | sama dengan `StatusRefund` |
| reason | varchar | alasan pembatalan |
| processed_by | FK null → users.id | |
| processed_at | timestamp null | |
| notes | text null | catatan petugas / referensi gateway |
| timestamps | | |

**promo_codes** — *disiapkan; aplikasi Flutter BELUM punya fitur promo.*
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | bigint PK | |
| code | varchar unique | |
| description | varchar | |
| discount_type | enum(`percent`,`fixed`) | |
| discount_value | bigint | |
| max_discount, min_purchase | bigint null | |
| quota, used_count | int | |
| starts_at, ends_at | timestamp | |
| is_active | boolean | |

### 2.2 Tabel tambahan yang ditemukan dari model Flutter

Tidak ada di daftar permintaan, tetapi datanya **sudah dipakai aplikasi**:

| Tabel usulan | Model Flutter | Isi |
|---|---|---|
| `destination_photos` | `FotoWisata` | galeri: destination_id, url, caption, sort_order |
| `facilities` | `Fasilitas` | destination_id, icon_key, name, name_en, description, description_en |
| `activities` | `Aktivitas` | destination_id, name(_en), description(_en), duration(_en), photo |
| `nearby_culinary` + `nearby_culinary_menus` | `Kuliner`, `MenuKuliner` | tempat makan dekat destinasi (nama, jarak, jam buka, harga, rating) — **perlu sumber data resmi** |
| `regional_dishes` | `MakananKhas` | makanan khas: name, origin(_en), description(_en), category, photo, destination_id null |
| `payment_methods` | `MetodePembayaran` | code PK, name(_en), short_name, description(_en), group (`virtual_account`/`instan`/`e_wallet`/`di_lokasi`), is_active |
| `personal_access_tokens` / sesi | — | bawaan Laravel Sanctum (lihat §6.4) |

---

## 3. Rancangan relasi tabel

### 3.1 Diagram

```mermaid
erDiagram
    users ||--o{ bookings : "membuat"
    users ||--o{ favorites : "menyukai"
    users ||--o{ reviews : "menulis"
    users ||--o{ notifications : "menerima"
    destination_categories ||--o{ destination_categories : "punya subkategori"
    destination_categories ||--o{ destinations : "kategori / subkategori"
    destinations ||--o{ tickets : "menjual"
    destinations ||--o{ destination_photos : "galeri"
    destinations ||--o{ facilities : "fasilitas"
    destinations ||--o{ activities : "aktivitas"
    destinations ||--o{ bookings : "dipesan"
    destinations ||--o{ favorites : "difavoritkan"
    destinations ||--o{ reviews : "diulas"
    bookings ||--|{ booking_details : "rincian tiket"
    tickets ||--o{ booking_details : "jenis tiket"
    bookings ||--o{ payments : "percobaan bayar"
    payment_methods ||--o{ payments : "metode"
    bookings ||--o| e_tickets : "menerbitkan"
    bookings ||--o{ refunds : "pengembalian"
    payments ||--o{ refunds : "dana dari"
    promo_codes ||--o{ bookings : "dipakai"
    bookings ||--o| reviews : "ulasan kunjungan"
```

### 3.2 Daftar foreign key

| Tabel.kolom | Mengacu ke | Saat induk dihapus (usulan) | Alasan |
|---|---|---|---|
| destination_categories.parent_id | destination_categories.id | RESTRICT | kategori berisi tidak boleh hilang |
| destinations.category_id | destination_categories.id | RESTRICT | |
| destinations.subcategory_id | destination_categories.id | SET NULL | |
| tickets.destination_id | destinations.id | RESTRICT | ada riwayat booking |
| destination_photos / facilities / activities .destination_id | destinations.id | CASCADE | data pelengkap |
| bookings.user_id | users.id | RESTRICT | **riwayat transaksi tidak boleh hilang** |
| bookings.destination_id | destinations.id | RESTRICT | |
| bookings.promo_code_id | promo_codes.id | SET NULL | |
| booking_details.booking_id | bookings.id | CASCADE | |
| booking_details.ticket_id | tickets.id | RESTRICT | |
| payments.booking_id | bookings.id | RESTRICT | audit keuangan |
| payments.payment_method_code | payment_methods.code | RESTRICT | |
| payments.confirmed_by | users.id | SET NULL | |
| e_tickets.booking_id (unique) | bookings.id | RESTRICT | |
| e_tickets.scanned_by | users.id | SET NULL | |
| favorites.user_id / destination_id | users.id / destinations.id | CASCADE | |
| notifications.notifiable_id / user_id | users.id | CASCADE | |
| notifications booking_id (di `data` / kolom) | bookings.id | SET NULL | |
| reviews.user_id | users.id | CASCADE (atau anonimkan) | perlu keputusan privasi |
| reviews.destination_id | destinations.id | CASCADE | |
| reviews.booking_id | bookings.id | SET NULL | |
| refunds.booking_id / payment_id | bookings.id / payments.id | RESTRICT | audit keuangan |
| refunds.processed_by | users.id | SET NULL | |

Indeks yang disarankan: `bookings(user_id, status)`, `bookings(visit_date)`,
`payments(booking_id, status)`, `payments(gateway_reference)`,
`notifications(notifiable_id, read_at)`, `reviews(destination_id)`,
pencarian `destinations(name, province)`.

---

## 4. Daftar kebutuhan API

> **Alamat endpoint (URL) BELUM ditetapkan** dan sengaja tidak ditulis di
> sini. Tabel berikut adalah *kebutuhan kemampuan* yang harus disediakan
> backend; nama rute ditentukan bersama tim backend lalu dicatat di dokumen
> terpisah. Kolom "Pemanggil Flutter" = method repository yang nanti
> diganti isinya.

### 4.1 Authentication
| Kemampuan | Masukan | Keluaran | Login? | Pemanggil Flutter |
|---|---|---|---|---|
| Daftar akun | name, email, phone, password, password_confirmation, persetujuan ketentuan | pengguna baru | tidak | `AuthRepository.daftar` |
| Masuk | email **atau** phone, password, remember | pengguna + sesi/token | tidak | `AuthRepository.masuk` |
| Keluar | — | — | ya | `AuthRepository.keluar` |
| Pengguna saat ini | — | pengguna | ya | `AuthRepository.pulihkanSesi` |
| Lupa / atur ulang kata sandi | email; token + kata sandi baru | — | tidak | *belum ada di UI* (tombol saat ini memberi info "belum tersedia") |
| Verifikasi email | token | — | — | *belum ada di UI* |

### 4.2 User Profile
| Kemampuan | Masukan | Keluaran | Pemanggil Flutter |
|---|---|---|---|
| Ubah nama & telepon | name, phone (unik) | pengguna | `AuthRepository.perbaruiProfil` |
| Unggah foto profil | file gambar (≤1,5 MB, JPG/PNG) | url foto | `AuthRepository.simpanFoto` |
| Hapus foto profil | — | — | `AuthRepository.hapusFoto` |
| Ganti email | email baru + verifikasi | — | *belum ada di UI (sengaja)* |

### 4.3 Destinations & Destination Categories
| Kemampuan | Masukan | Keluaran | Pemanggil Flutter |
|---|---|---|---|
| Cari / daftar destinasi | kata kunci (Indonesia **dan** English, lihat `istilah_pencarian.dart`), kategori, subkategori, provinsi, label, urutan (populer, rating, harga ↑↓), halaman | daftar `Wisata` + total | `WisataRepository.cari`, `ambilSemua` |
| Destinasi populer / terbaru / sorotan | jumlah | daftar `Wisata` | `ambilPopuler`, `ambilTerbaru`, `ambilSorotan` |
| Detail destinasi | id | wisata + galeri + tiket + fasilitas + aktivitas + kuliner sekitar + ulasan terbaru | `ambilDetail`, `ambilDetailLengkap` |
| Daftar provinsi yang punya destinasi | — | daftar string | `ambilDaftarLokasi` |
| Kategori & subkategori | (opsional) parent | daftar `Kategori` | `ambilSemuaKategori`, `ambilKategoriUtama`, `ambilSubkategori` |
| Makanan khas | kata kunci, kategori | daftar `MakananKhas` | `KulinerRepository.cari` |

### 4.4 Tickets
| Kemampuan | Masukan | Keluaran | Pemanggil Flutter |
|---|---|---|---|
| Tiket aktif per destinasi | destination id | daftar `Tiket` | bagian dari detail destinasi |

### 4.5 Bookings
| Kemampuan | Masukan | Keluaran | Pemanggil Flutter |
|---|---|---|---|
| Buat pesanan | `Pemesanan.toJson()`: wisata_id, tanggal_kunjungan, data pemesan, detail[tiket_id, jumlah] (**tanpa total**) | pesanan + total dihitung server | `PemesananRepository.buatPemesanan` |
| Daftar pesanan saya | filter status (aktif/riwayat), halaman | daftar `Pemesanan` (dengan pembayaran terakhir) | `pesananSaya`, `pesananAktif`, `pesananRiwayat`, `perjalananTerdekat` |
| Detail pesanan | id | `Pemesanan` + pembayaran terakhir + e-tiket + refund | `ambilPemesanan`, `pembayaranTerakhir`, `ambilETiket`, `ambilRefund` |
| Cek boleh dibatalkan | id | boleh/tidak + alasan | `alasanTidakBisaBatal` (aturan pindah ke server) |
| Batalkan pesanan | id, alasan | pesanan (status dibatalkan) + refund bila lunas | `batalkan` |

### 4.6 Payments
| Kemampuan | Masukan | Keluaran | Pemanggil |
|---|---|---|---|
| Daftar metode pembayaran aktif | — | daftar `MetodePembayaran` | `ambilMetodePembayaran` |
| Buat tagihan | booking id, kode metode | `Pembayaran` (VA/QRIS/tautan dari gateway, batas waktu) | `buatPembayaran` |
| Cek status pembayaran | booking id | `Pembayaran` terbaru | `periksaStatus` |
| **Notifikasi gateway (webhook)** | payload bertanda tangan dari gateway | — | **server ↔ gateway, bukan Flutter** |
| Konfirmasi bayar di lokasi | booking id | `Pembayaran` lunas | **aplikasi/dashboard petugas**, bukan aplikasi pengguna |

### 4.7 E-Tickets
| Kemampuan | Masukan | Keluaran | Pemanggil |
|---|---|---|---|
| E-tiket pesanan | booking id | `ETiket` (qr_token resmi) | `ambilETiket` |
| Validasi/pindai e-tiket | qr_token | sah/tidak + tandai digunakan | **petugas**, bukan aplikasi pengguna |

### 4.8 Favorites
| Kemampuan | Masukan | Keluaran | Pemanggil Flutter |
|---|---|---|---|
| Daftar favorit | — | daftar `Wisata` | `FavoritRepository.ambilDaftar` |
| Tambah / hapus favorit | destination id | status favorit | `FavoritRepository.ubah` |

### 4.9 Notifications
| Kemampuan | Masukan | Keluaran | Pemanggil Flutter |
|---|---|---|---|
| Daftar notifikasi | halaman | daftar `Notifikasi` (kode + data) | `milikSaya` → `gabungkanDariServer` |
| Tandai dibaca / semua dibaca | id / — | — | `tandaiDibaca`, `tandaiSemuaDibaca` |
| Jumlah belum dibaca | — | angka | `jumlahBelumDibaca` |
| Daftarkan perangkat untuk push | token perangkat | — | *belum ada (butuh FCM, §8)* |

### 4.10 Reviews
| Kemampuan | Masukan | Keluaran | Pemanggil |
|---|---|---|---|
| Ulasan per destinasi | destination id, halaman | daftar `Ulasan` + rata-rata | bagian dari detail destinasi |
| Tulis ulasan | booking id (status selesai), rating, komentar | `Ulasan` | *belum ada di UI* |

### 4.11 Refunds
| Kemampuan | Masukan | Keluaran | Pemanggil |
|---|---|---|---|
| Status refund pesanan | booking id | `PengajuanRefund` | `ambilRefund` |
| Ajukan refund | dibuat **otomatis oleh server** saat pesanan lunas dibatalkan | — | (bagian dari batalkan) |
| Proses refund | refund id, status baru, catatan | — | **dashboard admin / gateway** |

### 4.12 Format respons yang dibutuhkan Flutter
- JSON dengan **nama kolom yang sama seperti `fromJson`** (lihat §5) — atau Flutter disesuaikan; perlu keputusan (§9).
- Error validasi Laravel (HTTP 422) berisi pesan per kolom → ditampilkan lewat `AuthException` / `PemesananException` yang sudah ada.
- Daftar panjang memakai paginasi (`data`, `meta`).
- Teks data: kirim `*_en` bila tersedia; kalau tidak, Flutter menampilkan teks asli + catatan fallback (sudah jalan).

---

## 5. Pemetaan model Flutter ke tabel Laravel

Kolom kiri = kunci JSON yang **sudah dibaca** `fromJson` di Flutter.

| Model Flutter | Tabel | Pemetaan kunci (Flutter ← Laravel) | Catatan |
|---|---|---|---|
| `Pengguna` | users | id, nama←name, email, telepon←phone, foto←photo url | `fromJson` sudah menerima `name`/`phone` |
| `Kategori` | destination_categories | id, nama←name, slug, parent_id | tambah `nama_en` bila disetujui |
| `Wisata` | destinations | id, kategori_id←category_id, subkategori_id←subcategory_id, nama←name, lokasi←province, alamat←address, ringkasan(_en)←summary(_en), deskripsi(_en)←description(_en), harga_mulai←price_from, jam_operasional←opening_hours, latitude, longitude, rating←rating_avg, jumlah_ulasan←review_count, foto_utama←main_photo, label←labels, populer←is_popular, created_at | |
| `FotoWisata` | destination_photos | id, wisata_id, url, keterangan←caption, urutan←sort_order | |
| `Tiket` | tickets | id, wisata_id, jenis←type, keterangan(_en)←description(_en), harga←price, maks_per_pesanan←max_per_booking | |
| `Fasilitas` | facilities | id, wisata_id, nama(_en), keterangan(_en), ikon←icon_key | |
| `Aktivitas` | activities | id, wisata_id, nama(_en), deskripsi(_en), durasi(_en), foto | |
| `Kuliner`, `MenuKuliner` | nearby_culinary(+menus) | id, wisata_id, nama, foto, lokasi, jarak_km, deskripsi(_en), harga_min/maks, jam_buka, rating, jumlah_ulasan, label, menu_rekomendasi | butuh sumber resmi |
| `MakananKhas` | regional_dishes | id, nama, asal_daerah(_en), deskripsi(_en), kategori, foto, wisata_id | |
| `Ulasan` | reviews (+users.name) | id, wisata_id, user_id, nama_pengguna←users.name, rating, komentar←comment, created_at | |
| `Pemesanan` | bookings (+destinations) | id, kode_booking←booking_code, user_id, wisata_id, nama_wisata/foto_wisata←join destinations, tanggal_kunjungan←visit_date, nama/email/telepon_pemesan←booker_*, total_harga←total_amount, biaya_layanan←service_fee, status, created_at, dibatalkan_pada←cancelled_at, alasan_batal←cancel_reason, detail | `nama_wisata` diambil lewat relasi (tidak disimpan ganda) |
| `DetailPemesanan` | booking_details | id, pemesanan_id←booking_id, tiket_id, jenis_tiket←ticket_type, jumlah←quantity, harga_satuan←unit_price | salinan harga sengaja disimpan (riwayat) |
| `Pembayaran` | payments | id, pemesanan_id←booking_id, metode←payment_method_code, nomor_va←va_number, jumlah←amount, status, batas_waktu←expires_at, dibayar_pada←paid_at | tambah qr_string/payment_url ke model |
| `MetodePembayaran` | payment_methods | kode, nama(_en), singkatan, keterangan(_en), kelompok | **perlu `fromJson`** |
| `ETiket` | e_tickets | id, pemesanan_id, kode_qr←qr_token, status, created_at←issued_at | |
| `Favorit` | favorites | id, user_id, wisata_id, created_at | |
| `Notifikasi` | notifications | id, user_id, kategori, kode, data, judul/isi (cadangan), sudah_dibaca←read_at≠null, pemesanan_id, sumber=`server`, created_at | teks disusun Flutter dari `kode` + `data` |
| `PengajuanRefund` | refunds | id, pemesanan_id, jumlah←amount, status, created_at, alasan←reason | |
| `Preferensi` | — (lokal) | — | opsional disimpan di profil |
| `DrafPemesanan`, `DetailWisata`, `FilterWisata` | — | — | model bantu di aplikasi saja |

---

## 6. Rencana integrasi frontend & backend

### 6.1 Urutan kerja (usulan)

| Fase | Backend (Laravel) | Frontend (Flutter) | Selesai bila |
|---|---|---|---|
| 0. Persetujuan | Tinjau dokumen ini; putuskan §9 | — | keputusan tercatat |
| 1. Fondasi | Proyek Laravel, migrasi + seeder dari data contoh, Sanctum, format error | Tambah HTTP client (paket `http`, dijelaskan sebelum dipasang), `ApiClient` (base URL dari `--dart-define`), pemetaan error ke exception yang ada, antarmuka repository (§6.2) | tes repository versi lokal tetap lulus |
| 2. Data baca-saja | Destinasi, kategori, detail, tiket, makanan khas | `WisataRepository`/`KulinerRepository` versi API + tampilan error & coba lagi (§1.4) | Beranda/Jelajah/Detail dari server |
| 3. Akun | Auth + profil + foto | `AuthRepository` versi API; hapus akun lokal dari alur | login/daftar/profil dari server |
| 4. Favorit & notifikasi | Tabel + kemampuan §4.8–4.9; notifikasi dibuat server dengan `kode` + `data` | Versi API + cache | data sinkron antar perangkat |
| 5. Booking & pembayaran | Booking, aturan batal, payment gateway **sandbox**, webhook, e-tiket, refund | Versi API; **sembunyikan tombol simulasi** di mode API; tampilkan VA/QRIS asli | alur bayar sandbox berhasil end-to-end |
| 6. Ulasan & petugas | Tulis ulasan; dashboard petugas (konfirmasi bayar di lokasi, pindai e-tiket, proses refund) | Form ulasan (fitur baru, perlu desain) | — |
| 7. Pengujian | Feature test API | Tes repository dengan HTTP tiruan; uji Chrome terhadap server staging | semua tes lulus |

### 6.2 Abstraksi repository (perubahan Flutter yang disarankan)

Pola untuk setiap repository:

```dart
abstract class SumberPesanan {            // antarmuka
  Future<Pemesanan> buatPemesanan(DrafPemesanan draf);
  Future<List<Pemesanan>> pesananSaya();
  // ...
}
class PesananLokal implements SumberPesanan { ... }  // kode sekarang
class PesananApi   implements SumberPesanan { ... }  // memanggil Laravel
```

- `PemesananRepository` (dan lainnya) tetap menjadi pintu yang dipakai UI,
  tetapi isinya mendelegasikan ke `SumberPesanan` yang dipilih saat start
  (mode lokal untuk demo & tes, mode API untuk produksi).
- Method sinkron (§1.4) dipertahankan sebagai **pembaca cache**; cache diisi
  oleh method `muat…()` asinkron yang memanggil API lalu `notifyListeners()`.
  Dengan begitu halaman yang sudah ada tidak perlu diubah besar-besaran.
- Penyimpanan lokal **tetap dipakai** untuk: onboarding, preferensi bahasa &
  mata uang, dan (opsional) cache baca-saja.

### 6.3 Logika yang pindah dari Flutter ke Laravel

| Logika (sekarang di `PemesananRepository`/lainnya) | Pindah ke |
|---|---|
| Hitung ulang harga & total | server saat membuat booking |
| Kode booking | server |
| Nomor VA / QRIS | payment gateway via server |
| Status lunas, gagal, kedaluwarsa | webhook gateway + penjadwal server |
| Status otomatis Selesai / Gagal setelah tanggal lewat | penjadwal Laravel (scheduler) |
| Aturan pembatalan (belum bayar: kapan saja; lunas: maks H-1) | server (Flutter hanya menampilkan alasan dari server) |
| Penerbitan e-tiket & token QR | server |
| Pembuatan refund | server |
| Pembuatan notifikasi & pengingat kunjungan | server (event/queue + scheduler) |
| Hash kata sandi akun | Laravel (`Hash::make`); hash PBKDF2 lokal dihapus dari alur |

### 6.4 Token autentikasi (Flutter Web)

- **Jangan** menyimpan token akses di localStorage untuk produksi: bisa dibaca
  skrip lain (XSS). Paket "secure storage" di web pun tetap memakai
  penyimpanan browser.
- Usulan untuk **Flutter Web**: Laravel **Sanctum mode SPA** (sesi cookie
  `httpOnly` + CSRF), dengan aplikasi web dan API di domain yang sama atau
  subdomain yang diizinkan CORS.
- Jika nanti ada aplikasi **Android/iOS**: token Sanctum disimpan di
  penyimpanan aman perangkat (Keychain/Keystore) — paket baru, dijelaskan
  sebelum dipasang.
- Semua komunikasi wajib **HTTPS**. Kunci rahasia payment gateway **tidak
  pernah** ada di aplikasi Flutter.

---

## 7. Fitur yang masih simulasi

| Fitur | Bentuk simulasi sekarang | Pengganti |
|---|---|---|
| Data destinasi, tiket, fasilitas, aktivitas, kuliner sekitar, ulasan, metode bayar | `DataContoh`, `DataContohDetail` | database Laravel |
| Makanan khas | `DataKuliner` (dataset lokal, tanpa harga/alamat) | tabel `regional_dishes` |
| Akun & login | akun contoh (kata sandi contoh di kode) + akun lokal ber-hash di browser | Laravel Auth + Sanctum |
| Pembayaran VA/QRIS/e-wallet | nomor VA simulasi, QR **DEMO**, hasil dipilih pengguna lewat "Cek Status" | payment gateway + webhook |
| Bayar di lokasi | tombol "Simulasi: Konfirmasi Petugas Loket" | aplikasi/dashboard petugas |
| E-tiket | QR DEMO (`DEMO-EXPLORE-INDONESIA|…|TIDAK-BERLAKU`) | qr_token resmi + validasi saat dipindai |
| Status otomatis Selesai/Gagal, pengingat H-1 | dihitung saat aplikasi dibuka | scheduler server |
| Refund | status "Diajukan" saja, tanpa proses | proses admin/gateway |
| Notifikasi | dibuat aplikasi (lokal) | notifikasi server + push |
| Kurs USD | tetap Rp 16.000 = US$1 (`PreferensiRepository.rupiahPerUsd`) | kurs dari server (hanya tampilan) |
| Peta | ilustrasi + tautan Google Maps | (opsional) peta interaktif |
| Kontak bantuan | alamat `.example` berlabel CONTOH | kontak resmi |
| Terjemahan data | belum ada `*_en` → teks asli + catatan | kolom `*_en` dari server |
| Sinonim pencarian | `istilah_pencarian.dart` | pencarian server (boleh memakai daftar yang sama) |

---

## 8. Ketergantungan payment gateway & notifikasi

### 8.1 Payment gateway (contoh penyedia: Midtrans atau Xendit — **belum dipilih**)
- Akun merchant + verifikasi usaha; **sandbox** untuk pengembangan.
- Kunci server disimpan **hanya di Laravel** (`.env`).
- Server membuat tagihan → menyimpan `va_number` / QRIS / tautan e-wallet,
  `expires_at`, `gateway_reference`.
- **Webhook** HTTPS publik untuk perubahan status; wajib **verifikasi tanda
  tangan** dan **idempoten** (notifikasi yang sama tidak boleh memproses dua kali).
- Status lunas **hanya** dari webhook/pengecekan server (bukan dari aplikasi).
- Refund: lewat API gateway (jika didukung metode tersebut) atau transfer
  manual yang dicatat admin.
- Logo resmi bank/e-wallet dipakai sesuai pedoman gateway (sekarang aplikasi
  memakai kotak teks singkatan).

### 8.2 Notifikasi
- **Di dalam aplikasi**: tabel notifikasi (§2) + kemampuan §4.9 — cukup untuk
  menggantikan notifikasi lokal.
- **Push** ke perangkat: Firebase Cloud Messaging (proyek Firebase + paket
  Flutter baru; di web butuh service worker & izin browser).
- **Email** (konfirmasi pesanan, e-tiket): SMTP / layanan email.
- **Pengingat kunjungan & kedaluwarsa pembayaran**: Laravel scheduler + queue.
- **Real-time** (opsional): WebSocket (misal Laravel Reverb/Pusher). Tanpa ini,
  aplikasi cukup memuat ulang saat dibuka / ditarik ke bawah.

---

## 9. Keputusan yang perlu disetujui

1. **Nama kunci JSON**: Laravel API Resource mengeluarkan kunci yang sudah
   dibaca Flutter (bahasa Indonesia, mis. `nama`, `tanggal_kunjungan`) —
   *tanpa mengubah model Flutter* — **atau** model Flutter disesuaikan ke kunci
   bahasa Inggris.
2. **Terjemahan**: kolom `*_en` (sederhana, sudah didukung Flutter) atau tabel
   terjemahan terpisah (lebih fleksibel untuk banyak bahasa).
3. **Notifikasi**: tabel bawaan Laravel (pilihan A) atau tabel khusus (B).
4. **Autentikasi web**: Sanctum SPA (cookie) — usulan — atau token.
5. **Payment gateway**: penyedia, metode yang diaktifkan, kebijakan biaya.
6. **Aturan bisnis**: batas pembatalan (sekarang H-1), batas bayar online
   (sekarang 60 menit), biaya layanan (sekarang 0), syarat menulis ulasan.
7. **Promo**: kapan fitur promo dibuat (tabel sudah dirancang, UI belum ada).
8. **Data lokal demo**: data di browser pengguna uji **tidak** dimigrasikan ke
   server (data contoh), kecuali diputuskan lain.

Setelah keputusan di atas disetujui, langkah berikutnya adalah membuat migrasi
Laravel dan dokumen daftar endpoint resmi — **belum dikerjakan**.
