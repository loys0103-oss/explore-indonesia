<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Penjaga "hanya dari komputer server" untuk halaman admin dan API admin.
 *
 * Permintaan hanya diterima kalau datang dari laptop itu sendiri, yaitu
 * alamat 127.0.0.1 atau ::1 (yang dipakai saat membuka "localhost" atau
 * "127.0.0.1"). HP atau komputer lain di Wi-Fi yang sama datang dengan alamat
 * IP-nya sendiri (mis. 192.168.1.23), jadi ditolak dengan status 403.
 *
 * Alamat diambil dari REMOTE_ADDR, yaitu alamat asli sambungan jaringan.
 * Header seperti "X-Forwarded-For" sengaja TIDAK dipakai, karena header itu
 * bisa ditulis sendiri oleh pengirim untuk berpura-pura menjadi 127.0.0.1.
 */
class HanyaDariServer
{
    /** Alamat laptop itu sendiri (IPv4, IPv6, dan IPv4 dalam bentuk IPv6). */
    private const ALAMAT_LOKAL = ['127.0.0.1', '::1', '::ffff:127.0.0.1'];

    public const PESAN = 'Halaman admin hanya bisa dibuka dari komputer server.';

    public function handle(Request $request, Closure $next): Response
    {
        if (in_array($request->server('REMOTE_ADDR'), self::ALAMAT_LOKAL, true)) {
            return $next($request);
        }

        if ($request->is('api/*') || $request->expectsJson()) {
            return response()->json(['message' => self::PESAN], 403);
        }

        return response(self::halamanDitolak(), 403)
            ->header('Content-Type', 'text/html; charset=utf-8');
    }

    /** Halaman pendek yang tampil kalau admin dibuka dari HP / perangkat lain. */
    private static function halamanDitolak(): string
    {
        $pesan = e(self::PESAN);

        return <<<HTML
            <!doctype html>
            <html lang="id"><head><meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>Akses Ditolak</title>
            <style>
              body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;
                   font-family:system-ui,-apple-system,"Segoe UI",sans-serif;background:#f4f7fb;color:#1d2b3a;padding:16px}
              .kotak{max-width:420px;background:#fff;border-radius:16px;padding:28px;box-shadow:0 6px 24px rgba(0,0,0,.08);text-align:center}
              h1{font-size:20px;margin:0 0 10px} p{margin:0;line-height:1.6;color:#5b6b7c}
            </style></head>
            <body><div class="kotak"><h1>Akses ditolak</h1><p>{$pesan}</p></div></body></html>
            HTML;
    }
}
