<?php

namespace App\Http\Middleware;

use App\Models\Pengguna;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Penjaga API akun wisatawan (/api/akun/...). Dipasang SETELAH "auth:sanctum".
 * Hanya token milik wisatawan (tabel "pengguna") yang diterima. Token admin
 * ditolak, karena admin tidak punya profil, favorit, atau pesanan sendiri.
 */
class KhususWisatawan
{
    public function handle(Request $request, Closure $next): Response
    {
        if (! $request->user() instanceof Pengguna) {
            return response()->json([
                'message' => 'Khusus akun wisatawan.',
            ], 403);
        }

        return $next($request);
    }
}
