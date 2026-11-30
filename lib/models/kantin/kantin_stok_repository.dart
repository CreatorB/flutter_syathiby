import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/models/kantin/kantin_kesehatan_models.dart';
import 'package:syathiby/models/kantin/kantin_stok_models.dart';

/// Isi balasan server.
///
/// `ResponseInterceptor` sudah melepas satu lapis `data` jadi `res.data` sudah
/// berisi isi -- tapi tetap tolerant kalau someday belum dilepas.
Map<String, dynamic> _isi(dynamic body) {
  if (body is Map<String, dynamic>) {
    return body.containsKey('data') && body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
  }
  return <String, dynamic>{};
}

/// Rekap penjualan + stok sistem/fisik pada periode tertentu.
///
/// `cari` ikut dikirim ke server; daftar produk tetap difilter lagi di sisi
/// aplikasi karena server hanya memakai `cari` untuk agregasi penjualan.
final kantinStokRekapProvider =
    FutureProvider.autoDispose.family<KantinStokRekap, ({String key, String dari, String sampai, String cari})>(
  (ref, p) async {
    final res = await ref.watch(dioProvider).get<dynamic>(
      'kantin/stok.php',
      queryParameters: {
        'key': p.key,
        'act': 'rekap',
        'dari': p.dari,
        'sampai': p.sampai,
        if (p.cari.isNotEmpty) 'cari': p.cari,
      },
    );
    return KantinStokRekap.fromJson(_isi(res.data));
  },
);

/// Riwayat perubahan stok satu produk (append-only).
final kantinStokLogProvider =
    FutureProvider.autoDispose.family<KantinStokLogDaftar, ({String key, int idProduk})>((ref, p) async {
  final res = await ref.watch(dioProvider).get<dynamic>(
    'kantin/stok.php',
    queryParameters: {'key': p.key, 'act': 'log', 'id_produk': p.idProduk},
  );
  return KantinStokLogDaftar.fromJson(_isi(res.data));
});

/// Kesehatan data kantin: temuan yang tidak cocok atau mencurigakan.
final kantinStokKesehatanProvider =
    FutureProvider.autoDispose.family<KantinKesehatan, ({String key, String dari, String sampai})>((ref, p) async {
  final res = await ref.watch(dioProvider).get<dynamic>(
    'kantin/stok.php',
    queryParameters: {'key': p.key, 'act': 'kesehatan', 'dari': p.dari, 'sampai': p.sampai},
  );
  return KantinKesehatan.fromJson(_isi(res.data));
});

/// Catat hitungan stok fisik (opname). Server menyesuaikan stok sistem ke
/// hasil hitungan dan menulis baris riwayat baru.
Future<KantinStokOpnameHasil> kantinStokOpname(
  WidgetRef ref, {
  required String key,
  required int idProduk,
  required int stokFisik,
  String catatan = '',
  String? tanggal,
}) async {
  final res = await ref.read(dioProvider).post<dynamic>(
    'kantin/stok.php',
    data: {
      'key': key,
      'act': 'opname',
      'id_produk': idProduk,
      'stok_fisik': stokFisik,
      'catatan': catatan,
      if (tanggal != null && tanggal.isNotEmpty) 'tanggal': tanggal,
    },
    options: Options(contentType: Headers.formUrlEncodedContentType),
  );
  return KantinStokOpnameHasil.fromJson(_isi(res.data));
}

/// Catat koreksi barang masuk/keluar. Alasan wajib diisi (server menolak
/// bila kosong) dan riwayat ditulis sebagai baris baru.
Future<KantinStokKoreksiHasil> kantinStokKoreksi(
  WidgetRef ref, {
  required String key,
  required int idProduk,
  required String arah,
  required int jumlah,
  required String alasan,
}) async {
  final res = await ref.read(dioProvider).post<dynamic>(
    'kantin/stok.php',
    data: {
      'key': key,
      'act': 'koreksi',
      'id_produk': idProduk,
      'arah': arah,
      'jumlah': jumlah,
      'alasan': alasan,
    },
    options: Options(contentType: Headers.formUrlEncodedContentType),
  );
  return KantinStokKoreksiHasil.fromJson(_isi(res.data));
}
