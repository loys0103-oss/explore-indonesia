<?php

namespace App\Support;

/**
 * Menghitung pembagian biaya bersama (Rencana Liburan Bersama, Langkah 4).
 *
 * Cara hitung (sama untuk semua grup):
 * 1. Total semua pengeluaran dibagi RATA ke semua anggota.
 *    Rupiah tidak pakai desimal, jadi sisa pembagian (mis. Rp100.000 / 3)
 *    diberikan Rp1 per orang ke anggota paling awal. Jumlahnya tetap pas.
 * 2. Saldo tiap orang = yang sudah dibayar - bagiannya.
 *      saldo > 0  -> orang ini masih harus MENERIMA uang
 *      saldo < 0  -> orang ini masih harus MEMBAYAR
 * 3. Penyelesaian: yang kurang bayar mentransfer ke yang lebih bayar,
 *    dimulai dari jumlah terbesar, supaya jumlah transfer sesedikit mungkin.
 *
 * Contoh: Sarah bayar mobil Rp600.000, Budi bayar hotel Rp300.000, Ivana
 * belum bayar. Total Rp900.000 / 3 = Rp300.000 per orang.
 * Saldo: Sarah +300.000, Budi 0, Ivana -300.000 -> Ivana transfer ke Sarah.
 *
 * Transfer yang sudah DITANDAI LUNAS ikut dihitung: yang mentransfer
 * saldonya naik, yang menerima saldonya turun. Contoh di atas: setelah
 * "Ivana -> Sarah Rp300.000" ditandai lunas, saldo keduanya jadi 0 dan
 * daftar penyelesaian kosong (semua lunas).
 *
 * Kelas ini tidak menyentuh database, jadi mudah dites.
 */
class PembagianBiaya
{
    /**
     * @param  array<int, string>  $anggota  [pengguna_id => nama], urut sesuai bergabung
     * @param  array<int, array{pembayar_id:int, jumlah:int}>  $pengeluaran
     * @param  array<int, string>  $namaLain  nama pembayar yang sudah keluar dari grup
     * @param  array<int, array{dari_id:int, ke_id:int, jumlah:int}>  $pelunasan  transfer yang sudah ditandai lunas
     */
    public static function hitung(array $anggota, array $pengeluaran, array $namaLain = [], array $pelunasan = []): array
    {
        $total = array_sum(array_column($pengeluaran, 'jumlah'));
        $n = count($anggota);

        // Langkah 1: bagian masing-masing anggota.
        $bagian = [];
        $dasar = $n > 0 ? intdiv($total, $n) : 0;
        $sisa = $n > 0 ? $total % $n : 0;
        foreach (array_keys($anggota) as $urutan => $id) {
            $bagian[$id] = $dasar + ($urutan < $sisa ? 1 : 0);
        }

        // Berapa yang sudah dibayar tiap orang.
        $dibayar = array_fill_keys(array_keys($anggota), 0);
        foreach ($pengeluaran as $p) {
            $dibayar[$p['pembayar_id']] = ($dibayar[$p['pembayar_id']] ?? 0) + $p['jumlah'];
        }

        // Transfer yang sudah lunas: + untuk yang mengirim, - untuk yang menerima.
        $transfer = array_fill_keys(array_keys($dibayar), 0);
        foreach ($pelunasan as $t) {
            $transfer[$t['dari_id']] = ($transfer[$t['dari_id']] ?? 0) + $t['jumlah'];
            $transfer[$t['ke_id']] = ($transfer[$t['ke_id']] ?? 0) - $t['jumlah'];
            $dibayar += [$t['dari_id'] => 0, $t['ke_id'] => 0];
        }

        // Langkah 2: saldo. Pembayar yang sudah keluar grup tidak punya bagian,
        // tetapi uang yang ia talangi tetap harus dikembalikan.
        $nama = $anggota + $namaLain;
        $orang = [];
        foreach ($dibayar as $id => $sudahBayar) {
            $orang[] = [
                'pengguna_id' => $id,
                'nama' => $nama[$id] ?? 'Mantan anggota',
                'masih_anggota' => array_key_exists($id, $anggota),
                'sudah_bayar' => $sudahBayar,
                'bagian' => $bagian[$id] ?? 0,
                // Bersih transfer lunas: + = sudah mengirim, - = sudah menerima.
                'sudah_transfer' => $transfer[$id] ?? 0,
                'saldo' => $sudahBayar - ($bagian[$id] ?? 0) + ($transfer[$id] ?? 0),
            ];
        }

        $penyelesaian = self::penyelesaian($orang);

        return [
            'total' => $total,
            'jumlah_anggota' => $n,
            'per_orang' => $dasar,
            'orang' => $orang,
            'penyelesaian' => $penyelesaian,
            // Ada pengeluaran dan tidak ada lagi yang perlu transfer.
            'semua_lunas' => $total > 0 && $penyelesaian === [],
        ];
    }

    /** Langkah 3: siapa transfer ke siapa, berapa. */
    private static function penyelesaian(array $orang): array
    {
        $penerima = array_values(array_filter($orang, fn ($o) => $o['saldo'] > 0));
        $pembayar = array_values(array_filter($orang, fn ($o) => $o['saldo'] < 0));
        usort($penerima, fn ($a, $b) => $b['saldo'] <=> $a['saldo']);
        usort($pembayar, fn ($a, $b) => $a['saldo'] <=> $b['saldo']);

        $hasil = [];
        $i = 0;
        $j = 0;
        while ($i < count($pembayar) && $j < count($penerima)) {
            $jumlah = min(-$pembayar[$i]['saldo'], $penerima[$j]['saldo']);
            $hasil[] = [
                'dari' => ['pengguna_id' => $pembayar[$i]['pengguna_id'], 'nama' => $pembayar[$i]['nama']],
                'ke' => ['pengguna_id' => $penerima[$j]['pengguna_id'], 'nama' => $penerima[$j]['nama']],
                'jumlah' => $jumlah,
            ];
            $pembayar[$i]['saldo'] += $jumlah;
            $penerima[$j]['saldo'] -= $jumlah;
            if ($pembayar[$i]['saldo'] === 0) {
                $i++;
            }
            if ($penerima[$j]['saldo'] === 0) {
                $j++;
            }
        }

        return $hasil;
    }
}
