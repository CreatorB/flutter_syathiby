import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/models/kantin/kantin_kesehatan_models.dart';

void main() {
  final json = {
    'dari': '2026-11-01',
    'sampai': '2026-11-30',
    'status': 'bermasalah',
    'total': 3,
    'ringkasan': [
      {'kode': 'stok_minus', 'label': 'Stok sistem minus', 'level': 'tinggi', 'jumlah': 1},
      {'kode': 'belum_dicek', 'label': 'Stok belum dicek fisik', 'level': 'sedang', 'jumlah': 2},
    ],
    'item': [
      {
        'kode': 'stok_minus',
        'level': 'tinggi',
        'id_produk': 27,
        'kode_produk': 'KOPISUSU',
        'nama': 'Kopi Susu Emulator',
        'keterangan': 'Stok sistem minus 2 unit',
        'tanggal': '2026-11-30',
        'nilai': '-2',
      },
      {
        'kode': 'belum_dicek',
        'level': 'sedang',
        'id_produk': 28,
        'kode_produk': 'ROTIE',
        'nama': 'Roti Emulator',
        'keterangan': 'Stok sistem 3 unit belum pernah dicek fisik',
        'tanggal': '',
        'nilai': '3',
      },
    ],
  };

  test('kesehatan membaca ringkasan dan status', () {
    final k = KantinKesehatan.fromJson(json);
    expect(k.status, 'bermasalah');
    expect(k.aman, isFalse);
    expect(k.total, 3);
    expect(k.ringkasan.length, 2);
    expect(k.ringkasan.first.kode, 'stok_minus');
    expect(k.ringkasan.first.jumlah, 1);
    expect(k.ringkasan.last.level, 'sedang');
  });

  test('kesehatan memisahkan temuan per jenis', () {
    final k = KantinKesehatan.fromJson(json);
    expect(k.itemOf('stok_minus').length, 1);
    expect(k.itemOf('belum_dicek').single.nama, 'Roti Emulator');
    expect(k.itemOf('tidak_ada'), isEmpty);
    expect(k.itemOf('stok_minus').single.idProduk, 27);
  });

  test('kesehatan dengan data kosong tetap terbaca', () {
    final k = KantinKesehatan.fromJson({
      'dari': '2026-11-30',
      'sampai': '2026-11-30',
      'status': 'aman',
      'total': 0,
      'ringkasan': [],
      'item': [],
    });
    expect(k.aman, isTrue);
    expect(k.total, 0);
    expect(k.item, isEmpty);
  });
}
