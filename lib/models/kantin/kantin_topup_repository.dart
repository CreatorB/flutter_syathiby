import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/models/kantin/kantin_topup_models.dart';
import 'package:syathiby/res/environment_config.dart';

/// Isi balasan server.
///
/// `ResponseInterceptor` sudah melepas satu lapis `data` jadi `res.data` sudah
/// berisi isi -- tapi tetap-tolerant kalau someday belum dilepas.
Map<String, dynamic> _isi(dynamic body) {
  if (body is Map<String, dynamic>) {
    return body.containsKey('data') && body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
  }
  return <String, dynamic>{};
}

/// Boleh verifikasi top-up atau tidak (hanya tim keuangan).
///
/// Dipakai supaya menu verifikasi disembunyikan dari kasir -- kasir menjaga
/// aktivitas keseharian di lapangan, bukan ACC uang. Server tetap yang
/// memutuskan; ini cuma supaya kasir tidak melihat menu yang tidak bisa dipakai.
final kantinTopupBolehProvider = FutureProvider<bool>((ref) async {
  final u = ref.watch(getCurrentUserProvider);
  final key = '${u?.key}';
  if (key.isEmpty || key == 'null') return false;
  try {
    final res = await ref.watch(dioProvider).get<dynamic>(
      'kantin/topup.php',
      queryParameters: {'key': key, 'act': 'boleh'},
    );
    final data = _isi(res.data);
    final n = data['boleh'];
    return n is num ? n.toInt() == 1 : false;
  } catch (_) {
    return false;
  }
});

/// Daftar pengajuan top-up saldo (hanya tim keuangan yang boleh).
///
/// Server yang menentukan hak akses: kalau pemanggil bukan
/// `pengadaan_keuangan`/akses penuh, endpoint membalas errCode 03 dan
/// interceptor melempar RestException berisi pesan server.
final kantinTopupProvider =
    FutureProvider.autoDispose.family<TopupDaftar, ({String key, String status})>(
  (ref, p) async {
    final res = await ref.watch(dioProvider).get<dynamic>(
      'kantin/topup.php',
      queryParameters: {'key': p.key, 'act': 'list', 'status': p.status},
    );
    return TopupDaftar.fromJson(_isi(res.data));
  },
);

/// Setujui satu pengajuan top-up saldo.
///
/// `catatanAdmin` opsional: catatan tim keuangan yang tersimpan di
/// pengajuan (tidak pernah dikirim ke aplikasi wali).
Future<void> kantinTopupSetuju(
  WidgetRef ref, {
  required String key,
  required int id,
  String catatanAdmin = '',
}) async {
  await ref.read(dioProvider).get<dynamic>(
    'kantin/topup.php',
    queryParameters: {
      'key': key,
      'act': 'setuju',
      'id': '$id',
      'catatan_admin': catatanAdmin,
    },
  );
}

/// Tolak satu pengajuan top-up saldo (alasan wajib).
///
/// `catatanAdmin` opsional, diisi bareng penolakan.
Future<void> kantinTopupTolak(
  WidgetRef ref, {
  required String key,
  required int id,
  required String alasan,
  String catatanAdmin = '',
}) async {
  await ref.read(dioProvider).get<dynamic>(
    'kantin/topup.php',
    queryParameters: {
      'key': key,
      'act': 'tolak',
      'id': '$id',
      'alasan': alasan,
      'catatan_admin': catatanAdmin,
    },
  );
}

/// Ubah (atau kosongkan) catatan admin pada pengajuan yang sudah diproses.
///
/// Server mencatat perubahannya di log aktivitas.
Future<void> kantinTopupCatatan(
  WidgetRef ref, {
  required String key,
  required int id,
  required String catatanAdmin,
}) async {
  await ref.read(dioProvider).get<dynamic>(
    'kantin/topup.php',
    queryParameters: {
      'key': key,
      'act': 'catatan',
      'id': '$id',
      'catatan_admin': catatanAdmin,
    },
  );
}

/// Setujui banyak pengajuan sekali jalan.
Future<TopupBulkHasil> kantinTopupBulkSetuju(
  WidgetRef ref, {
  required String key,
  required List<int> ids,
  String catatanAdmin = '',
}) async {
  final res = await ref.read(dioProvider).get<dynamic>(
    'kantin/topup.php',
    queryParameters: {
      'key': key,
      'act': 'bulk_setuju',
      'ids': ids.join(','),
      'catatan_admin': catatanAdmin,
    },
  );
  return TopupBulkHasil.fromJson(_isi(res.data));
}

/// Tolak banyak pengajuan sekali jalan (alasan wajib).
Future<TopupBulkHasil> kantinTopupBulkTolak(
  WidgetRef ref, {
  required String key,
  required List<int> ids,
  required String alasan,
  String catatanAdmin = '',
}) async {
  final res = await ref.read(dioProvider).get<dynamic>(
    'kantin/topup.php',
    queryParameters: {
      'key': key,
      'act': 'bulk_tolak',
      'ids': ids.join(','),
      'alasan': alasan,
      'catatan_admin': catatanAdmin,
    },
  );
  return TopupBulkHasil.fromJson(_isi(res.data));
}

/// Alamat bukti transfer (bukti_tf). Berkasnya ada di luar docroot, jadi
/// hanya bisa diambil lewat endpoint yang memeriksa session.
String kantinTopupBuktiUrl(String key, int id) =>
    '${EnvironmentConfig.baseUrl}kantin/topup.php?key=$key&act=bukti&id=$id';
