<?php

namespace Tests\Feature;

use App\Models\Pengguna;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * Daftar akun & login pakai nomor HP.
 *
 * Jalankan:  php artisan test --filter=DaftarAkunApiTest
 * Memakai database SQLite sementara (Supabase tidak disentuh). Tes ini
 * memastikan pengecekan nomor HP (regexp_replace) juga jalan di SQLite.
 */
class DaftarAkunApiTest extends TestCase
{
    use RefreshDatabase;

    protected function beforeRefreshingDatabase()
    {
        if (config('database.default') !== 'sqlite' || config('database.connections.sqlite.database') !== ':memory:') {
            $this->fail('Tes harus memakai SQLite :memory: (lihat phpunit.xml), bukan database sungguhan.');
        }
    }

    private function daftar(array $isian = [])
    {
        return $this->postJson('/api/akun/daftar', array_merge([
            'nama' => 'Wisatawan Baru',
            'email' => 'baru@email.com',
            'hp' => '+62 812-1111-2222',
            'password' => 'rahasia123',
        ], $isian));
    }

    public function test_daftar_akun_baru_berhasil(): void
    {
        $this->daftar()->assertSuccessful();

        $this->assertDatabaseHas('pengguna', [
            'email' => 'baru@email.com',
            'status' => 'Aktif',
        ]);
    }

    public function test_nomor_hp_yang_sama_ditolak_walau_ditulis_berbeda(): void
    {
        $this->daftar()->assertSuccessful();

        // '0812...' sama dengan '+62 812...'
        $this->daftar(['email' => 'lain@email.com', 'hp' => '081211112222'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['hp']);

        $this->assertSame(1, Pengguna::count());
    }

    public function test_bisa_login_pakai_nomor_hp(): void
    {
        $this->daftar()->assertSuccessful();

        $this->postJson('/api/akun/masuk', [
            'identitas' => '0812-1111-2222',
            'password' => 'rahasia123',
        ])->assertOk()->assertJsonStructure(['token']);
    }

    public function test_fungsi_regexp_replace_sqlite_sama_seperti_postgresql(): void
    {
        $hasil = \DB::selectOne(
            "select regexp_replace('a-b-c', '-', '', 'g') as semua, regexp_replace('a-b-c', '-', '') as pertama, regexp_replace(null, 'x', '') as kosong"
        );

        $this->assertSame('abc', $hasil->semua);
        $this->assertSame('ab-c', $hasil->pertama);
        $this->assertNull($hasil->kosong);
    }
}
