// Alamat API mengikuti alamat yang sedang membuka aplikasi (port 8000),
// supaya aplikasi jalan di laptop (localhost) dan di HP (alamat IP laptop).
import 'package:explore_indonesia/data/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String alamat(String halaman) => ApiClient.alamatOtomatis(Uri.parse(halaman));

  test('dibuka di laptop', () {
    expect(alamat('http://localhost:8080/'), 'http://localhost:8000/api');
    expect(alamat('http://127.0.0.1:8080/#/beranda'), 'http://127.0.0.1:8000/api');
  });

  test('dibuka di HP lewat alamat IP laptop', () {
    expect(alamat('http://192.168.1.5:8080/'), 'http://192.168.1.5:8000/api');
    expect(alamat('http://10.0.0.7:5000/#/detail?id=3'), 'http://10.0.0.7:8000/api');
  });

  test('alamat IPv6 ditulis dalam kurung siku', () {
    expect(alamat('http://[::1]:8080/'), 'http://[::1]:8000/api');
  });

  test('tanpa host (bukan di browser, mis. saat tes) memakai 127.0.0.1', () {
    expect(alamat('file:///C:/proyek/'), 'http://127.0.0.1:8000/api');
    expect(ApiClient.alamatDasar, 'http://127.0.0.1:8000/api');
  });
}
