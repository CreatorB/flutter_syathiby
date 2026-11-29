import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/models/kantin/kantin_titipan_models.dart';
import 'package:syathiby/presentation/kantin/produk_manuel_sheet.dart';

KantinPenitip penitip(int id, String nama, [String kontak = '']) =>
    KantinPenitip.fromJson({
      'id_penitip': id,
      'nama': nama,
      'kontak': kontak,
    });

void main() {
  final daftar = [
    penitip(7, 'Hasan Basri', '085156081434'),
    penitip(13, 'Penitip Uji Emulator', '08990000999'),
    penitip(21, 'Peni Titip Santri'),
  ];

  test('saran penitip cocok tanpa membedakan huruf besar-kecil', () {
    final hasil = penitipSaran(daftar, 'PENITIP UJI');
    expect(hasil.map((p) => p.nama), ['Penitip Uji Emulator']);
  });

  test('saran penitip cocok pada sebagian nama', () {
    final hasil = penitipSaran(daftar, 'pen');
    expect(hasil.map((p) => p.nama), [
      'Penitip Uji Emulator',
      'Peni Titip Santri',
    ]);
  });

  test('saran penitip cocok sebagian pada nama', () {
    final hasil = penitipSaran(daftar, 'basri');
    expect(hasil.single.nama, 'Hasan Basri');
  });

  test('saran penitip kosong saat teks kosong atau tidak cocok', () {
    expect(penitipSaran(daftar, ''), isEmpty);
    expect(penitipSaran(daftar, '   '), isEmpty);
    expect(penitipSaran(daftar, 'tidak ada'), isEmpty);
  });

  test('saran penitip dibatasi lima nama', () {
    final banyak = List.generate(
      12,
      (i) => penitip(i + 1, 'Penitip ${i + 1}'),
    );
    expect(penitipSaran(banyak, 'penitip').length, 5);
  });
}
