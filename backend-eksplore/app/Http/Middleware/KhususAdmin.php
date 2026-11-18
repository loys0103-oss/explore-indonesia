<?php

namespace App\Http\Middleware;

use App\Models\Admin;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Penjaga API admin. Dipasang SETELAH "auth:sanctum":
 * - tanpa token / token salah  -> 401 (sudah ditolak oleh auth:sanctum)
 * - token wisatawan (Pengguna) -> 403 "Khusus Admin Utama"
 * - token Admin                -> boleh lanjut
 *
 * Kenapa perlu? auth:sanctum menerima token SIAPA SAJA yang valid, termasuk
 * token wisatawan dari aplikasi Flutter. Middleware ini memastikan pemilik
 * token benar-benar akun di tabel "admin".
 */
class KhususAdmin
{
    public function handle(Request $request, Closure $next): Response
    {
        if (! $request->user() instanceof Admin) {
            return response()->json([
                'message' => 'Khusus Admin Utama. Akun ini tidak boleh memakai API admin.',
            ], 403);
        }

        return $next($request);
    }
}
