import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/utils/pengingat_absen.dart';

void main() {
  DateTime jam(int h, int m) => DateTime(2026, 12, 1, h, m);

  group('parseJamKerja', () {
    test('baca "08:00 s/d 16:00"', () {
      final p = parseJamKerja('08:00 s/d 16:00');
      expect(p!.mulai, 480);
      expect(p.selesai, 960);
    });

    test('shift melewati tengah malam dihitung benar', () {
      final p = parseJamKerja('22:00 s/d 07:00');
      expect(p!.mulai, 1320);
      expect(p.selesai, 1860);
    });

    test('format tidak dikenal mengembalikan null', () {
      expect(parseJamKerja(null), isNull);
      expect(parseJamKerja(''), isNull);
      expect(parseJamKerja('08:00'), isNull);
      expect(parseJamKerja('jam s/d malam'), isNull);
    });
  });

  group('hitungPengingatAbsen', () {
    test('pengingat masuk muncul 3 menit sebelum jam masuk', () {
      final p = hitungPengingatAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: false,
        sekarang: jam(7, 57),
      );
      expect(p, isNotNull);
      expect(p!.jenis, JenisPengingatAbsen.masuk);
      expect(p.jam, '08:00');
      expect(p.pesan, contains('08:00'));
    });

    test('pengingat masuk hilang di luar jendela', () {
      final p = hitungPengingatAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: false,
        sekarang: jam(6, 30),
      );
      expect(p, isNull);
    });

    test('pengingat pulang muncul 3 menit setelah jam pulang', () {
      final p = hitungPengingatAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: false,
        perluAbsenPulang: true,
        sekarang: jam(16, 1),
      );
      expect(p, isNotNull);
      expect(p!.jenis, JenisPengingatAbsen.pulang);
      expect(p.jam, '16:00');
    });

    test('pengingat pulang hilang sebelum jam pulang', () {
      final p = hitungPengingatAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: false,
        perluAbsenPulang: true,
        sekarang: jam(15, 50),
      );
      expect(p, isNull);
    });

    test('tidak ada pengingat kalau absen masuk dan pulang sudah lengkap', () {
      final p = hitungPengingatAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: false,
        perluAbsenPulang: false,
        sekarang: jam(7, 57),
      );
      expect(p, isNull);
    });

    test('pengingat tidak muncul kalau jam kerja tidak terbaca', () {
      final p = hitungPengingatAbsen(
        jamKerja: null,
        perluAbsenMasuk: true,
        perluAbsenPulang: true,
        sekarang: jam(7, 57),
      );
      expect(p, isNull);
    });

    test('pesan berbeda sebelum dan sesudah jam masuk', () {
      final sebelum = hitungPengingatAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: false,
        sekarang: jam(7, 58),
      );
      final sesudah = hitungPengingatAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: false,
        sekarang: jam(8, 1),
      );
      expect(sebelum!.pesan, isNot(sesudah!.pesan));
      expect(sesudah.pesan, contains('sudah dibuka'));
    });
  });

  group('hitungJadwalNotifikasiAbsen', () {
    test('notifikasi masuk dijadwalkan 3 menit setelah jam masuk', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: false,
        sekarang: jam(6, 0),
      );
      expect(j.masuk, DateTime(2026, 12, 1, 8, 3));
      expect(j.jamMasuk, '08:00');
      expect(j.pulang, isNull);
    });

    test('notifikasi pulang dijadwalkan 3 menit setelah jam pulang', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: false,
        perluAbsenPulang: true,
        sekarang: jam(9, 0),
      );
      expect(j.pulang, DateTime(2026, 12, 1, 16, 3));
      expect(j.jamPulang, '16:00');
      expect(j.masuk, isNull);
    });

    test('waktu hari ini yang sudah lewat digeser ke besok', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: false,
        sekarang: jam(9, 0),
      );
      expect(j.masuk, DateTime(2026, 12, 2, 8, 3));
    });

    test('absen lengkap tidak menjadwalkan apa pun', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: false,
        perluAbsenPulang: false,
        sekarang: jam(9, 0),
      );
      expect(j.kosong, isTrue);
      expect(j.masuk, isNull);
      expect(j.pulang, isNull);
    });

    test('shift tengah malam dihitung dengan jam pulang 07:03', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: '22:00 s/d 07:00',
        perluAbsenMasuk: false,
        perluAbsenPulang: true,
        sekarang: jam(23, 0),
      );
      expect(j.jamPulang, '07:00');
      expect(j.pulang, DateTime(2026, 12, 2, 7, 3));
    });

    test('jeda notifikasi masuk dan pulang dipakai terpisah', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: true,
        sekarang: jam(6, 0),
        jedaMasukMenit: 5,
        jedaPulangMenit: 7,
      );
      expect(j.masuk, DateTime(2026, 12, 1, 8, 5));
      expect(j.pulang, DateTime(2026, 12, 1, 16, 7));
    });

    test('jeda nol membuat notifikasi tepat pada jam absen', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: '08:00 s/d 16:00',
        perluAbsenMasuk: true,
        perluAbsenPulang: false,
        sekarang: jam(6, 0),
        jedaMasukMenit: 0,
      );
      expect(j.masuk, DateTime(2026, 12, 1, 8, 0));
    });

    test('jam kerja tidak terbaca tidak menjadwalkan apa pun', () {
      final j = hitungJadwalNotifikasiAbsen(
        jamKerja: null,
        perluAbsenMasuk: true,
        perluAbsenPulang: true,
        sekarang: jam(7, 0),
      );
      expect(j.kosong, isTrue);
    });
  });
}
