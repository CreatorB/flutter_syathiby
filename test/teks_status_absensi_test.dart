import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/utils/teks_status_absensi.dart';

void main() {
  group('teksStatusAbsensi', () {
    test('status late ditulis dalam bahasa Indonesia', () {
      expect(teksStatusAbsensi('late'), 'terlambat');
    });

    test('status ontime ditulis dalam bahasa Indonesia', () {
      expect(teksStatusAbsensi('ontime'), 'tepat waktu');
    });

    test('status before the time ditulis dalam bahasa Indonesia', () {
      expect(teksStatusAbsensi('before the time'), 'pulang sebelum waktunya');
    });

    test('status nodistance ditulis dalam bahasa Indonesia', () {
      expect(teksStatusAbsensi('nodistance'), 'terlalu jauh dari lokasi');
    });

    test('status yang tidak dikenal ditampilkan apa adanya', () {
      expect(teksStatusAbsensi('sebab lain'), 'sebab lain');
    });

    test('status kosong menghasilkan teks kosong', () {
      expect(teksStatusAbsensi(null), '');
    });
  });
}
