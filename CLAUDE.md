# Proyek Eksplore Indonesia

Tugas kelompok mata kuliah Rekayasa Perangkat Lunak, metode RAD.
Aplikasi untuk menemukan wisata alam, pantai, dan kuliner Indonesia,
melihat info destinasi, dan memesan tiket online.

## Arsitektur
- explore-indonesia/          → Flutter (aplikasi wisatawan), dijalankan di Chrome
- explore-indonesia/Design/   → gambar desain Figma aplikasi pengguna
- backend-eksplore/           → Laravel, SATU backend (API) untuk Flutter dan admin web
- Database: Supabase (PostgreSQL), schema `laravel`
- Admin web: backend-eksplore/resources/admin/index.html
- Hanya ada satu jenis admin: Admin Utama

## Aturan kerja
- Jelaskan dengan bahasa Indonesia yang sederhana, kami masih pemula.
- Kerjakan SATU langkah dulu, lalu berhenti dan beri tahu cara mengetesnya.
- Nama tabel & kolom HARUS sama dengan data di file admin index.html
  (lihat objek DATA_AWAL), supaya admin tidak perlu banyak diubah.
- Jangan pernah membaca, menampilkan, atau mengubah password di file .env.
- Tabel yang sudah pindah ke Laravel didaftarkan di array DI_SERVER
  di file admin; tabel lain tetap pakai localStorage dulu.
  - Jangan mematikan server "php artisan serve" yang sedang berjalan di terminal saya. Kalau perlu server untuk tes, pakai terminal sendiri dengan port lain (misalnya 8001), lalu matikan lagi setelah selesai.