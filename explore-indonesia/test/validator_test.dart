// Tes pemeriksa isian formulir (lib/utils/validator.dart).
import 'package:explore_indonesia/utils/validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Email', () {
    test('kosong ditolak', () {
      expect(Validator.email(''), 'Email wajib diisi');
    });
    test('format salah ditolak', () {
      expect(Validator.email('sarah@'), isNotNull);
      expect(Validator.email('sarah.email.com'), isNotNull);
    });
    test('format benar diterima', () {
      expect(Validator.email('sarah.amanda@email.com'), isNull);
    });
  });

  group('Email atau telepon (Login)', () {
    test('nomor HP Indonesia diterima', () {
      expect(Validator.emailAtauTelepon('0812-3456-7890'), isNull);
      expect(Validator.emailAtauTelepon('+6281234567890'), isNull);
    });
    test('teks acak ditolak', () {
      expect(Validator.emailAtauTelepon('abc'), isNotNull);
    });
    test('ada @ tapi email salah -> pesan email', () {
      expect(
        Validator.emailAtauTelepon('a@b'),
        startsWith('Format email belum benar'),
      );
    });
  });

  group('Kata sandi', () {
    test('kurang dari 8 karakter ditolak', () {
      expect(
        Validator.kataSandiBaru('1234567'),
        'Kata sandi minimal 8 karakter',
      );
    });
    test('8 karakter diterima', () {
      expect(Validator.kataSandiBaru('12345678'), isNull);
    });
    test('konfirmasi harus sama', () {
      expect(
        Validator.konfirmasiKataSandi('abcdefgh', 'abcdefgi'),
        'Konfirmasi kata sandi tidak sama',
      );
      expect(Validator.konfirmasiKataSandi('abcdefgh', 'abcdefgh'), isNull);
    });
  });
}
