<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Nama pendek penjaga yang dipakai di routes/api.php (Tahap 7).
        $middleware->alias([
            'admin' => \App\Http\Middleware\KhususAdmin::class,
            'wisatawan' => \App\Http\Middleware\KhususWisatawan::class,
            'server' => \App\Http\Middleware\HanyaDariServer::class,   // hanya dari laptop server
        ]);

        // Urutan penjaga: "server" diperiksa PALING DULU (sebelum token, batas
        // percobaan, dan pencarian data), lalu token, lalu "admin"/"wisatawan",
        // baru setelah itu Laravel mencari datanya (mis. pesanan nomor 5).
        // Tanpa ini, HP bisa mendapat jawaban 404 "tidak ditemukan" dan jadi
        // tahu nomor pesanan mana yang ada.
        $middleware->prependToPriorityList(
            before: \Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests::class,
            prepend: \App\Http\Middleware\HanyaDariServer::class,
        );
        $middleware->appendToPriorityList(
            after: \Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests::class,
            append: \App\Http\Middleware\KhususAdmin::class,
        );
        $middleware->appendToPriorityList(
            after: \Illuminate\Contracts\Auth\Middleware\AuthenticatesRequests::class,
            append: \App\Http\Middleware\KhususWisatawan::class,
        );

        // Kalau belum login, Laravel biasanya MENGARAHKAN (redirect) ke halaman
        // bernama "login". Aplikasi ini tidak punya halaman itu, sehingga dulu
        // permintaan dari tab browser (yang tidak meminta JSON) berakhir dengan
        // error 500 "Route [login] not defined".
        // Sekarang: alamat /api/* tidak diarahkan ke mana pun -> selalu dijawab
        // JSON 401 {"message":"Unauthenticated."}. Alamat lain diarahkan ke
        // halaman login admin.
        $middleware->redirectGuestsTo(
            fn (Request $request) => $request->is('api/*') ? null : '/admin/index.html',
        );
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
