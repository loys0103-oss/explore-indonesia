<?php

/*
 * CORS = izin bagi halaman web dari alamat LAIN untuk memanggil API ini.
 *
 * Aplikasi Flutter web berjalan di alamat berbeda dari Laravel
 * (mis. http://localhost:8080 atau http://192.168.1.5:8080 saat dibuka dari HP),
 * jadi browser hanya mau memanggil API kalau Laravel mengizinkan alamat itu.
 *
 * Yang diizinkan (port berapa pun):
 * - laptop itu sendiri: localhost, 127.0.0.1, [::1]
 * - alamat jaringan lokal (Wi-Fi rumah/kampus/hotspot):
 *   192.168.x.x, 10.x.x.x, 172.16.x.x – 172.31.x.x
 * - alamat aplikasi online yang ditulis di variabel FRONTEND_URL (lihat bawah)
 * Situs lain di internet TIDAK diizinkan.
 *
 * Catatan: halaman admin tidak butuh CORS (satu alamat dengan API), dan API
 * admin tetap ditolak dari HP oleh penjaga "server" (HanyaDariServer).
 */
return [
    'paths' => ['api/*'],

    'allowed_methods' => ['*'],

    // Alamat aplikasi yang sudah online (mis. https://nama-situs.netlify.app)
    // diatur lewat variabel FRONTEND_URL di server (Railway), bukan di kode.
    // Boleh lebih dari satu, dipisah koma. Tanpa garis miring "/" di akhir.
    'allowed_origins' => array_values(array_filter(array_merge(
        ['https://rats-genes-visible-highest.trycloudflare.com'],
        array_map(fn ($alamat) => rtrim(trim($alamat), '/'), explode(',', (string) env('FRONTEND_URL', '')))
    ))),

    'allowed_origins_patterns' => [
        '#^https?://(localhost|127\.0\.0\.1|\[::1\])(:\d+)?$#',
        '#^https?://192\.168\.\d{1,3}\.\d{1,3}(:\d+)?$#',
        '#^https?://10\.\d{1,3}\.\d{1,3}\.\d{1,3}(:\d+)?$#',
        '#^https?://172\.(1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3}(:\d+)?$#',
    ],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    // Token dikirim lewat header Authorization (bukan cookie), jadi tidak perlu.
    'supports_credentials' => false,
];
