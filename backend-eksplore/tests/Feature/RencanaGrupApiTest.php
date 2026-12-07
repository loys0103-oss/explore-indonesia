<?php

namespace Tests\Feature;

use App\Models\Pengguna;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Rencana Liburan Bersama — Langkah 2: API grup & undangan.
 *
 * Jalankan:  php artisan test --filter=RencanaGrupApiTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 */
class RencanaGrupApiTest extends TestCase
{
    use RefreshDatabase;

    protected function beforeRefreshingDatabase()
    {
        if (config('database.default') !== 'sqlite' || config('database.connections.sqlite.database') !== ':memory:') {
            $this->fail('Tes harus memakai SQLite :memory: (lihat phpunit.xml), bukan database sungguhan.');
        }
    }

    private function pengguna(string $nama): Pengguna
    {
        return Pengguna::create([
            'nama' => $nama,
            'email' => strtolower($nama).'@contoh.id',
            'hp' => '0812',
            'bergabung' => '2026-12-01',
            'status' => 'Aktif',
        ]);
    }

    /** Sarah membuat rencana, lalu mengembalikan jawabannya. */
    private function sarahMembuatRencana(Pengguna $sarah): array
    {
        Sanctum::actingAs($sarah);

        return $this->postJson('/api/akun/rencana', [
            'nama' => 'Liburan ke Bali',
            'tanggal_mulai' => '2026-12-20',
            'tanggal_selesai' => '2026-12-23',
        ])->assertCreated()->json();
    }

    public function test_tanpa_login_ditolak(): void
    {
        $this->getJson('/api/akun/rencana')->assertUnauthorized();
    }

    public function test_membuat_rencana_menjadikan_pembuat_anggota_pertama(): void
    {
        $sarah = $this->pengguna('Sarah');
        $rencana = $this->sarahMembuatRencana($sarah);

        $this->assertSame('Liburan ke Bali', $rencana['nama']);
        $this->assertSame('Pembuat', $rencana['peran_saya']);
        $this->assertSame(1, $rencana['jumlah_anggota']);
        $this->assertSame('Sarah', $rencana['anggota'][0]['nama']);
        $this->assertMatchesRegularExpression('/^[A-Z2-9]{8}$/', $rencana['kode_undangan']);
        // Email/HP anggota tidak ikut dibagikan.
        $this->assertArrayNotHasKey('email', $rencana['anggota'][0]);

        $this->getJson('/api/akun/rencana')->assertOk()->assertJsonCount(1)
            ->assertJsonPath('0.nama', 'Liburan ke Bali');
    }

    public function test_isian_salah_ditolak_dengan_pesan_indonesia(): void
    {
        Sanctum::actingAs($this->pengguna('Sarah'));

        $this->postJson('/api/akun/rencana', [
            'nama' => 'ab',
            'tanggal_mulai' => '2026-12-20',
            'tanggal_selesai' => '2026-12-10',
        ])->assertStatus(422)
            ->assertJsonPath('errors.nama.0', 'Nama rencana minimal 3 huruf.')
            ->assertJsonPath('errors.tanggal_selesai.0', 'Tanggal selesai tidak boleh sebelum tanggal mulai.');
    }

    public function test_teman_bisa_melihat_undangan_lalu_bergabung_lewat_kode(): void
    {
        $sarah = $this->pengguna('Sarah');
        $budi = $this->pengguna('Budi');
        $rencana = $this->sarahMembuatRencana($sarah);
        $kode = $rencana['kode_undangan'];

        Sanctum::actingAs($budi);

        // Sebelum bergabung: Budi belum bisa membuka isi grup.
        $this->getJson("/api/akun/rencana/{$rencana['id']}")->assertNotFound();

        // Pratinjau undangan (kode huruf kecil tetap diterima).
        $this->getJson('/api/akun/rencana/undangan/'.strtolower($kode))->assertOk()
            ->assertJsonPath('nama', 'Liburan ke Bali')
            ->assertJsonPath('pembuat', 'Sarah')
            ->assertJsonPath('jumlah_anggota', 1)
            ->assertJsonPath('sudah_anggota', false);

        // Bergabung.
        $this->postJson('/api/akun/rencana/gabung', ['kode' => $kode])->assertCreated()
            ->assertJsonPath('peran_saya', 'Anggota')
            ->assertJsonPath('jumlah_anggota', 2)
            ->assertJsonPath('anggota.1.nama', 'Budi');

        // Bergabung lagi tidak dobel.
        $this->postJson('/api/akun/rencana/gabung', ['kode' => $kode])->assertOk()
            ->assertJsonPath('jumlah_anggota', 2);

        // Sekarang Budi bisa membuka grupnya dan melihatnya di daftar.
        $this->getJson("/api/akun/rencana/{$rencana['id']}")->assertOk();
        $this->getJson('/api/akun/rencana')->assertJsonCount(1);
    }

    public function test_kode_undangan_salah_ditolak(): void
    {
        Sanctum::actingAs($this->pengguna('Budi'));

        $this->postJson('/api/akun/rencana/gabung', ['kode' => 'SALAH123'])->assertNotFound()
            ->assertJsonPath('message', 'Kode undangan tidak ditemukan atau sudah tidak berlaku.');
    }

    public function test_hanya_pembuat_yang_bisa_mengubah_dan_menghapus(): void
    {
        $sarah = $this->pengguna('Sarah');
        $budi = $this->pengguna('Budi');
        $rencana = $this->sarahMembuatRencana($sarah);

        Sanctum::actingAs($budi);
        $this->postJson('/api/akun/rencana/gabung', ['kode' => $rencana['kode_undangan']]);

        $this->putJson("/api/akun/rencana/{$rencana['id']}", ['nama' => 'Ganti nama'])->assertForbidden();
        $this->deleteJson("/api/akun/rencana/{$rencana['id']}")->assertForbidden();

        Sanctum::actingAs($sarah);
        $this->putJson("/api/akun/rencana/{$rencana['id']}", ['nama' => 'Liburan ke Lombok'])->assertOk()
            ->assertJsonPath('nama', 'Liburan ke Lombok');
        $this->deleteJson("/api/akun/rencana/{$rencana['id']}")->assertOk();
        $this->assertDatabaseCount('rencana', 0);
        $this->assertDatabaseCount('anggota_rencana', 0);
    }

    public function test_anggota_bisa_keluar_tapi_pembuat_tidak(): void
    {
        $sarah = $this->pengguna('Sarah');
        $budi = $this->pengguna('Budi');
        $rencana = $this->sarahMembuatRencana($sarah);

        $this->postJson("/api/akun/rencana/{$rencana['id']}/keluar")->assertStatus(422);

        Sanctum::actingAs($budi);
        $this->postJson('/api/akun/rencana/gabung', ['kode' => $rencana['kode_undangan']]);
        $this->postJson("/api/akun/rencana/{$rencana['id']}/keluar")->assertOk();
        $this->getJson('/api/akun/rencana')->assertJsonCount(0);
    }
}
