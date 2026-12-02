<?php

namespace Database\Seeders;

use App\Models\Destinasi;
use Illuminate\Database\Seeder;

/**
 * Mengisi tabel destinasi.
 * - Kolom dasar sama dengan DATA_AWAL.destinasi di resources/admin/index.html.
 * - Kolom tambahan (ringkasan, jamBuka, latitude, longitude, label, subkategori,
 *   foto) diambil dari data contoh aplikasi Flutter
 *   (explore-indonesia/lib/data/data_contoh.dart).
 * - 5 destinasi terakhir berasal dari Flutter dan sebelumnya belum ada di Supabase.
 *
 * AMAN dijalankan ulang:
 * - Destinasi yang SUDAH ADA (dicocokkan lewat nama) tidak ditimpa. Hanya kolom
 *   tambahan yang masih KOSONG yang diisi. Perubahan dari admin tetap aman.
 * - Destinasi yang BELUM ADA dibuat lengkap.
 *
 * Jalankan: php artisan db:seed --class=DestinasiSeeder
 */
class DestinasiSeeder extends Seeder
{
    /** Kolom tambahan untuk Flutter. */
    private const KOLOM_TAMBAHAN = ['ringkasan', 'jamBuka', 'latitude', 'longitude', 'label', 'subkategori', 'foto'];

    public function run(): void
    {
        foreach ($this->data() as $baris) {
            $destinasi = Destinasi::where('nama', $baris['nama'])->first();

            if (! $destinasi) {
                Destinasi::create($baris);
                continue;
            }

            foreach (self::KOLOM_TAMBAHAN as $kolom) {
                if ($destinasi->$kolom === null && array_key_exists($kolom, $baris)) {
                    $destinasi->$kolom = $baris[$kolom];
                }
            }
            $destinasi->save();
        }
    }

    private function data(): array
    {
        return [
            // ---- 7 destinasi dari DATA_AWAL (admin) + kolom tambahan dari Flutter ----
            ['nama' => 'Kepulauan Raja Ampat', 'provinsi' => 'Papua Barat', 'kategori' => 'Pantai', 'harga' => 1125000, 'rating' => 4.8, 'status' => 'Aktif', 'populer' => true,
             'deskripsi' => 'Kepulauan karang eksotis dengan biodiversitas laut terbaik di dunia dan laguna pirus yang mempesona.', 'alamat' => 'Waisai, Kabupaten Raja Ampat, Papua Barat Daya',
             'ringkasan' => 'Kepulauan Karst Tropis', 'jamBuka' => '06.00 - 18.00 WIT', 'latitude' => -0.2346, 'longitude' => 130.5079, 'label' => ['Bahari', 'UNESCO'], 'subkategori' => null, 'foto' => 'raja_ampat.jpg'],
            ['nama' => 'TN Bromo Tengger Semeru', 'provinsi' => 'Jawa Timur', 'kategori' => 'Alam', 'harga' => 350000, 'rating' => 4.7, 'status' => 'Aktif', 'populer' => true,
             'deskripsi' => 'Pemandangan kaldera kawah spektakuler dan golden sunrise magis di atas lautan pasir vulkanik.', 'alamat' => 'Kabupaten Probolinggo, Jawa Timur',
             'ringkasan' => 'Kaldera Vulkanik Aktif', 'jamBuka' => '24 Jam', 'latitude' => -7.9425, 'longitude' => 112.9530, 'label' => ['Gunung', 'Petualangan'], 'subkategori' => 'Gunung', 'foto' => 'bromo.jpg'],
            ['nama' => 'Candi Borobudur', 'provinsi' => 'Jawa Tengah', 'kategori' => 'Alam', 'harga' => 50000, 'rating' => 4.8, 'status' => 'Aktif', 'populer' => true,
             'deskripsi' => 'Candi Buddha terbesar di dunia peninggalan Dinasti Syailendra dengan ribuan relief dinding bersejarah.', 'alamat' => 'Jl. Badrawati, Kawasan Candi Borobudur, Kabupaten Magelang, Jawa Tengah 56553',
             'ringkasan' => 'Candi Buddha Terbesar', 'jamBuka' => '06.30 - 17.00 WIB', 'latitude' => -7.6079, 'longitude' => 110.2038, 'label' => ['Budaya', 'Cagar Budaya'], 'subkategori' => null, 'foto' => 'borobudur.jpg'],
            ['nama' => 'Labuan Bajo & P. Padar', 'provinsi' => 'Nusa Tenggara Timur', 'kategori' => 'Pantai', 'harga' => 850000, 'rating' => 4.9, 'status' => 'Aktif', 'populer' => true,
             'deskripsi' => 'Gugusan pulau eksotis habitat satwa komodo, perbukitan savana ikonis, dan keajaiban pantai.', 'alamat' => 'Labuan Bajo, Manggarai Barat, NTT',
             'ringkasan' => 'Habitat Komodo & Savana', 'jamBuka' => '06.00 - 18.00 WITA', 'latitude' => -8.4966, 'longitude' => 119.8877, 'label' => ['Safari', 'Bahari'], 'subkategori' => null, 'foto' => 'labuan_bajo.jpg'],
            ['nama' => 'Danau Toba & Samosir', 'provinsi' => 'Sumatera Utara', 'kategori' => 'Alam', 'harga' => 150000, 'rating' => 4.6, 'status' => 'Aktif', 'populer' => false,
             'deskripsi' => 'Danau vulkanik terbesar di Asia Tenggara dengan Pulau Samosir di tengahnya.', 'alamat' => 'Kabupaten Samosir, Sumatera Utara',
             'ringkasan' => 'Danau Vulkanik Terbesar', 'jamBuka' => '24 Jam', 'latitude' => 2.6845, 'longitude' => 98.8756, 'label' => ['Danau', 'Budaya'], 'subkategori' => 'Danau', 'foto' => 'danau_toba.jpg'],
            // Nusa Penida & Taman Laut Bunaken: Flutter tidak punya datanya, kolom tambahan dibiarkan kosong (isi lewat admin).
            ['nama' => 'Nusa Penida', 'provinsi' => 'Bali', 'kategori' => 'Pantai', 'harga' => 250000, 'rating' => 4.7, 'status' => 'Aktif', 'populer' => false,
             'deskripsi' => 'Tebing dramatis Kelingking Beach dan spot manta di perairan biru Bali.', 'alamat' => 'Klungkung, Bali'],
            ['nama' => 'Taman Laut Bunaken', 'provinsi' => 'Sulawesi Utara', 'kategori' => 'Pantai', 'harga' => 450000, 'rating' => 4.7, 'status' => 'Draf', 'populer' => false,
             'deskripsi' => 'Taman laut dengan dinding karang curam dan ratusan jenis ikan tropis.', 'alamat' => 'Kota Manado, Sulawesi Utara'],

            // ---- 5 destinasi dari Flutter yang sebelumnya belum ada di Supabase ----
            ['nama' => 'Air Terjun Tumpak Sewu', 'provinsi' => 'Jawa Timur', 'kategori' => 'Alam', 'harga' => 20000, 'rating' => 4.8, 'status' => 'Aktif', 'populer' => false,
             'deskripsi' => 'Air terjun bertingkat berbentuk tirai setengah lingkaran dengan latar Gunung Semeru, dikelilingi tebing hijau yang rimbun.', 'alamat' => 'Sidomulyo, Pronojiwo, Kabupaten Lumajang, Jawa Timur',
             'ringkasan' => 'Tirai Air Seribu', 'jamBuka' => '07.00 - 16.00 WIB', 'latitude' => -8.2306, 'longitude' => 112.9177, 'label' => ['Air Terjun', 'Petualangan'], 'subkategori' => 'Air Terjun', 'foto' => 'tumpak_sewu.jpg'],
            ['nama' => 'Hutan Pinus Mangunan', 'provinsi' => 'DI Yogyakarta', 'kategori' => 'Alam', 'harga' => 5000, 'rating' => 4.6, 'status' => 'Aktif', 'populer' => false,
             'deskripsi' => 'Hamparan pohon pinus yang menjulang tinggi, cocok untuk berjalan santai, berfoto, dan menikmati udara sejuk perbukitan Bantul.', 'alamat' => 'Mangunan, Dlingo, Kabupaten Bantul, DI Yogyakarta',
             'ringkasan' => 'Hutan Pinus Sejuk', 'jamBuka' => '06.00 - 17.00 WIB', 'latitude' => -7.9297, 'longitude' => 110.4317, 'label' => ['Hutan', 'Keluarga'], 'subkategori' => 'Hutan', 'foto' => 'hutan_pinus_mangunan.jpg'],
            ['nama' => 'Bukit Sikunir', 'provinsi' => 'Jawa Tengah', 'kategori' => 'Alam', 'harga' => 15000, 'rating' => 4.7, 'status' => 'Aktif', 'populer' => false,
             'deskripsi' => 'Bukit di Dataran Tinggi Dieng dengan pemandangan matahari terbit dan deretan gunung Sindoro, Sumbing, serta Merapi di kejauhan.', 'alamat' => 'Desa Sembungan, Kejajar, Kabupaten Wonosobo, Jawa Tengah',
             'ringkasan' => 'Golden Sunrise Dieng', 'jamBuka' => '03.00 - 17.00 WIB', 'latitude' => -7.2366, 'longitude' => 109.9254, 'label' => ['Bukit', 'Sunrise'], 'subkategori' => 'Bukit', 'foto' => 'bukit_sikunir.jpg'],
            ['nama' => 'Gunung Rinjani', 'provinsi' => 'Nusa Tenggara Barat', 'kategori' => 'Alam', 'harga' => 150000, 'rating' => 4.9, 'status' => 'Aktif', 'populer' => false,
             'deskripsi' => 'Gunung berapi tertinggi kedua di Indonesia dengan jalur pendakian Sembalun yang berpadang savana dan Danau Segara Anak di kalderanya.', 'alamat' => 'Taman Nasional Gunung Rinjani, Lombok, Nusa Tenggara Barat',
             'ringkasan' => 'Pendakian Danau Segara Anak', 'jamBuka' => 'Pendakian 06.00 - 15.00 WITA', 'latitude' => -8.4113, 'longitude' => 116.4573, 'label' => ['Gunung', 'Petualangan'], 'subkategori' => 'Gunung', 'foto' => 'gunung_rinjani.jpg'],
            ['nama' => 'Pantai Kelingking', 'provinsi' => 'Bali', 'kategori' => 'Pantai', 'harga' => 25000, 'rating' => 4.8, 'status' => 'Aktif', 'populer' => false,
             'deskripsi' => 'Tebing karang berbentuk kepala dinosaurus dengan pasir putih dan laut biru toska yang menjadi ikon Nusa Penida.', 'alamat' => 'Bunga Mekar, Nusa Penida, Kabupaten Klungkung, Bali',
             'ringkasan' => 'Tebing T-Rex Nusa Penida', 'jamBuka' => '06.00 - 18.00 WITA', 'latitude' => -8.7509, 'longitude' => 115.4747, 'label' => ['Pantai', 'Bahari'], 'subkategori' => null, 'foto' => 'pantai_kelingking.jpg'],
        ];
    }
}
