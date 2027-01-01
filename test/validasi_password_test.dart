import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/presentation/login/login_screen.dart';
import 'package:syathiby/presentation/setting/change_password_screen.dart';

void main() {
  group('Kata sandi bebas tanpa batas panjang', () {
    test('sandi satu karakter lolos validasi di layar ubah password', () {
      expect(
        validasiPasswordWajibIsi('a', pesan: 'Password lama wajib diisi'),
        isNull,
      );
      expect(
        validasiPasswordWajibIsi('a', pesan: 'Password baru wajib diisi'),
        isNull,
      );
      expect(validasiKonfirmasiPassword('a', 'a'), isNull);
    });

    test('sandi satu karakter lolos validasi di layar login', () {
      expect(validasiPasswordLogin('a'), isNull);
    });

    test('sandi kosong ditolak di layar ubah password', () {
      expect(
        validasiPasswordWajibIsi('', pesan: 'Password lama wajib diisi'),
        'Password lama wajib diisi',
      );
      expect(
        validasiPasswordWajibIsi(null, pesan: 'Password baru wajib diisi'),
        'Password baru wajib diisi',
      );
      expect(
        validasiKonfirmasiPassword('', 'abc'),
        'Konfirmasi password wajib diisi',
      );
      expect(
        validasiKonfirmasiPassword(null, 'abc'),
        'Konfirmasi password wajib diisi',
      );
    });

    test('sandi kosong ditolak di layar login', () {
      expect(validasiPasswordLogin(''), 'Password wajib diisi');
      expect(validasiPasswordLogin(null), 'Password wajib diisi');
    });

    test('konfirmasi yang berbeda dari sandi baru ditolak', () {
      expect(
        validasiKonfirmasiPassword('abc', 'abd'),
        'Konfirmasi password tidak sama dengan password baru',
      );
    });

    test('kata sandi panjang tanpa batas tetap diterima', () {
      final sandiPanjang = 'a' * 200;
      expect(
        validasiPasswordWajibIsi(sandiPanjang,
            pesan: 'Password baru wajib diisi'),
        isNull,
      );
      expect(validasiKonfirmasiPassword(sandiPanjang, sandiPanjang), isNull);
    });
  });
}
