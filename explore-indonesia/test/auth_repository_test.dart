// Tes login & daftar lokal (lib/data/auth_repository.dart).
import 'package:explore_indonesia/data/auth_repository.dart';
import 'package:explore_indonesia/data/penyimpanan_lokal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final auth = AuthRepository.instance;

  setUp(() async {
    // Penyimpanan palsu (kosong) khusus untuk tes.
    SharedPreferences.setMockInitialValues({});
    await PenyimpananLokal.siapkan();
    await auth.keluar();
  });

  test('login akun contoh berhasil', () async {
    final p = await auth.masuk(
      identitas: 'sarah.amanda@email.com',
      kataSandi: 'jelajah123',
      ingatSaya: false,
    );
    expect(p.nama, 'Sarah Amanda');
    expect(auth.sudahMasuk, isTrue);
  });

  test('login dengan nomor telepon juga berhasil', () async {
    final p = await auth.masuk(
      identitas: '0812-3456-7890',
      kataSandi: 'jelajah123',
      ingatSaya: false,
    );
    expect(p.email, 'sarah.amanda@email.com');
  });

  test('kata sandi salah ditolak', () async {
    expect(
      () => auth.masuk(
        identitas: 'sarah.amanda@email.com',
        kataSandi: 'salah',
        ingatSaya: false,
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('"Ingat saya" menyimpan sesi, keluar menghapusnya', () async {
    await auth.masuk(
      identitas: 'sarah.amanda@email.com',
      kataSandi: 'jelajah123',
      ingatSaya: true,
    );
    expect(PenyimpananLokal.ambilSesi()?.nama, 'Sarah Amanda');

    await auth.keluar();
    expect(PenyimpananLokal.ambilSesi(), isNull);
    expect(auth.sudahMasuk, isFalse);
  });

  test('daftar akun baru lalu bisa login', () async {
    await auth.daftar(
      nama: 'Budi Santoso',
      email: 'budi@email.com',
      telepon: '081111111111',
      kataSandi: 'rahasia123',
    );
    final p = await auth.masuk(
      identitas: 'budi@email.com',
      kataSandi: 'rahasia123',
      ingatSaya: false,
    );
    expect(p.nama, 'Budi Santoso');
  });

  test('email yang sudah terdaftar ditolak', () async {
    expect(
      () => auth.daftar(
        nama: 'Sarah Lain',
        email: 'SARAH.AMANDA@email.com',
        telepon: '089999999999',
        kataSandi: 'rahasia123',
      ),
      throwsA(isA<AuthException>()),
    );
  });
}
