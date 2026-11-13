<?php

namespace Database\Seeders;

use App\Models\Destinasi;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel destinasi dengan data contoh yang sama
 * dengan DATA_AWAL.destinasi di public/admin/index.html.
 * Jalankan: php artisan db:seed --class=DestinasiSeeder
 */
class DestinasiSeeder extends Seeder
{
    public function run(): void
    {
        $data = [
            ['nama' => 'Kepulauan Raja Ampat', 'provinsi' => 'Papua Barat', 'kategori' => 'Pantai', 'harga' => 1125000, 'rating' => 4.8, 'status' => 'Aktif', 'populer' => true, 'deskripsi' => 'Kepulauan karang eksotis dengan biodiversitas laut terbaik di dunia dan laguna pirus yang mempesona.', 'alamat' => 'Waisai, Kabupaten Raja Ampat, Papua Barat Daya'],
            ['nama' => 'TN Bromo Tengger Semeru', 'provinsi' => 'Jawa Timur', 'kategori' => 'Alam', 'harga' => 350000, 'rating' => 4.7, 'status' => 'Aktif', 'populer' => true, 'deskripsi' => 'Pemandangan kaldera kawah spektakuler dan golden sunrise magis di atas lautan pasir vulkanik.', 'alamat' => 'Kabupaten Probolinggo, Jawa Timur'],
            ['nama' => 'Candi Borobudur', 'provinsi' => 'Jawa Tengah', 'kategori' => 'Alam', 'harga' => 50000, 'rating' => 4.8, 'status' => 'Aktif', 'populer' => true, 'deskripsi' => 'Candi Buddha terbesar di dunia peninggalan Dinasti Syailendra dengan ribuan relief dinding bersejarah.', 'alamat' => 'Jl. Badrawati, Kawasan Candi Borobudur, Kabupaten Magelang, Jawa Tengah 56553'],
            ['nama' => 'Labuan Bajo & P. Padar', 'provinsi' => 'Nusa Tenggara Timur', 'kategori' => 'Pantai', 'harga' => 850000, 'rating' => 4.9, 'status' => 'Aktif', 'populer' => true, 'deskripsi' => 'Gugusan pulau eksotis habitat satwa komodo, perbukitan savana ikonis, dan keajaiban pantai.', 'alamat' => 'Labuan Bajo, Manggarai Barat, NTT'],
            ['nama' => 'Danau Toba & Samosir', 'provinsi' => 'Sumatera Utara', 'kategori' => 'Alam', 'harga' => 150000, 'rating' => 4.6, 'status' => 'Aktif', 'populer' => false, 'deskripsi' => 'Danau vulkanik terbesar di Asia Tenggara dengan Pulau Samosir di tengahnya.', 'alamat' => 'Kabupaten Samosir, Sumatera Utara'],
            ['nama' => 'Nusa Penida', 'provinsi' => 'Bali', 'kategori' => 'Pantai', 'harga' => 250000, 'rating' => 4.7, 'status' => 'Aktif', 'populer' => false, 'deskripsi' => 'Tebing dramatis Kelingking Beach dan spot manta di perairan biru Bali.', 'alamat' => 'Klungkung, Bali'],
            ['nama' => 'Taman Laut Bunaken', 'provinsi' => 'Sulawesi Utara', 'kategori' => 'Pantai', 'harga' => 450000, 'rating' => 4.7, 'status' => 'Draf', 'populer' => false, 'deskripsi' => 'Taman laut dengan dinding karang curam dan ratusan jenis ikan tropis.', 'alamat' => 'Kota Manado, Sulawesi Utara'],
        ];

        foreach ($data as $baris) {
            // Kalau nama sudah ada, datanya diperbarui (tidak dobel).
            Destinasi::updateOrCreate(['nama' => $baris['nama']], $baris);
        }
    }
}
