<?php

namespace App\Providers;

use Illuminate\Database\Events\ConnectionEstablished;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Supabase (PostgreSQL) punya fungsi regexp_replace, SQLite tidak.
        // Pengguna::denganHp() memakai fungsi itu untuk mengecek nomor HP
        // (daftar, login pakai HP, ubah profil). Supaya fitur itu juga jalan
        // di database lokal SQLite (laptop & tes), fungsinya kita tambahkan
        // sendiri ke SQLite. Database PostgreSQL tidak disentuh.
        Event::listen(ConnectionEstablished::class, function (ConnectionEstablished $event) {
            if ($event->connection->getDriverName() !== 'sqlite') {
                return;
            }

            $pdo = $event->connection->getPdo();

            // Cara kerjanya sama seperti regexp_replace di PostgreSQL:
            // tanpa flag 'g' hanya kecocokan pertama yang diganti.
            $regexpReplace = function ($teks, $pola, $pengganti, $flag = '') {
                if ($teks === null) {
                    return null;
                }

                $batas = str_contains((string) $flag, 'g') ? -1 : 1;
                $polaPhp = '/'.str_replace('/', '\/', (string) $pola).'/u';

                return preg_replace($polaPhp, (string) $pengganti, (string) $teks, $batas);
            };

            if ($pdo instanceof \Pdo\Sqlite) {
                $pdo->createFunction('regexp_replace', $regexpReplace, -1);
            } else {
                $pdo->sqliteCreateFunction('regexp_replace', $regexpReplace, -1);
            }
        });
    }
}
