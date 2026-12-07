<?php

namespace Tests\Feature;

use App\Models\Destinasi;
use App\Models\Pengguna;
use App\Models\Rencana;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * Rencana Liburan Bersama — Langkah 1: tabel & model.
 *
 * Jalankan:  php artisan test --filter=RencanaLiburanTabelTest
 * Memakai database SQLite sementara (Supabase tidak disentuh).
 */
class RencanaLiburanTabelTest extends TestCase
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

    private function destinasi(string $nama): Destinasi
    {
        return Destinasi::forceCreate(['nama' => $nama, 'provinsi' => 'Bali', 'status' => 'Aktif']);
    }

    public function test_rencana_baru_otomatis_mendapat_kode_undangan_unik(): void
    {
        $sarah = $this->pengguna('Sarah');

        $a = Rencana::create(['nama' => 'Liburan Bali', 'pembuat_id' => $sarah->id]);
        $b = Rencana::create(['nama' => 'Liburan Bromo', 'pembuat_id' => $sarah->id]);

        $this->assertMatchesRegularExpression('/^[A-Z2-9]{8}$/', $a->kode_undangan);
        $this->assertNotSame($a->kode_undangan, $b->kode_undangan);
    }

    public function test_anggota_usulan_suara_dan_pengeluaran_tersimpan(): void
    {
        $sarah = $this->pengguna('Sarah');
        $budi = $this->pengguna('Budi');
        $bali = $this->destinasi('Pantai Kuta');

        $rencana = Rencana::create(['nama' => 'Liburan Bali', 'pembuat_id' => $sarah->id]);
        $rencana->anggota()->create(['pengguna_id' => $sarah->id, 'peran' => 'Pembuat']);
        $rencana->anggota()->create(['pengguna_id' => $budi->id]);

        $usulan = $rencana->usulan()->create([
            'destinasi_id' => $bali->id, 'pengusul_id' => $budi->id, 'catatan' => 'Pantainya bagus',
        ]);
        $usulan->suara()->create(['pengguna_id' => $sarah->id]);
        $usulan->suara()->create(['pengguna_id' => $budi->id]);

        $rencana->pengeluaran()->create([
            'judul' => 'Sewa mobil', 'kategori' => 'Transportasi',
            'jumlah' => 600000, 'pembayar_id' => $sarah->id,
        ]);

        $this->assertTrue($rencana->punyaAnggota($budi->id));
        $this->assertSame('Anggota', $rencana->anggota()->where('pengguna_id', $budi->id)->value('peran'));
        $this->assertSame(2, $usulan->suara()->count());
        $this->assertSame(600000, $rencana->pengeluaran()->first()->jumlah);
    }

    public function test_satu_orang_tidak_bisa_memilih_usulan_yang_sama_dua_kali(): void
    {
        $sarah = $this->pengguna('Sarah');
        $rencana = Rencana::create(['nama' => 'Liburan Bali', 'pembuat_id' => $sarah->id]);
        $usulan = $rencana->usulan()->create([
            'destinasi_id' => $this->destinasi('Pantai Kuta')->id, 'pengusul_id' => $sarah->id,
        ]);
        $usulan->suara()->create(['pengguna_id' => $sarah->id]);

        $this->expectException(QueryException::class);
        $usulan->suara()->create(['pengguna_id' => $sarah->id]);
    }

    public function test_menghapus_rencana_ikut_menghapus_isinya(): void
    {
        $sarah = $this->pengguna('Sarah');
        $rencana = Rencana::create(['nama' => 'Liburan Bali', 'pembuat_id' => $sarah->id]);
        $rencana->anggota()->create(['pengguna_id' => $sarah->id, 'peran' => 'Pembuat']);
        $usulan = $rencana->usulan()->create([
            'destinasi_id' => $this->destinasi('Pantai Kuta')->id, 'pengusul_id' => $sarah->id,
        ]);
        $usulan->suara()->create(['pengguna_id' => $sarah->id]);
        $rencana->pengeluaran()->create(['judul' => 'Hotel', 'jumlah' => 1000000, 'pembayar_id' => $sarah->id]);

        $rencana->delete();

        foreach (['anggota_rencana', 'usulan_destinasi', 'suara_usulan', 'pengeluaran_rencana'] as $tabel) {
            $this->assertDatabaseCount($tabel, 0);
        }
    }
}
