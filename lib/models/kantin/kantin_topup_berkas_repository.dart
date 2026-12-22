import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:syathiby/models/kantin/kantin_topup_models.dart';
import 'package:syathiby/res/environment_config.dart';

const _alamatTopup = 'kantin/topup.php';

/// Batas ukuran berkas yang diterima server (5 MB).
const int topupBerkasMaksBytes = 5242880;

/// Galat berkas dengan pesan yang sudah enak dibaca pengguna.
class TopupBerkasException implements Exception {
  const TopupBerkasException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Dio terpisah untuk unduhan: jawabannya biner, jadi interceptor bersama
/// (yang selalu parses JSON) tidak boleh dipakai.
Dio _dioBiner() {
  return Dio(
    BaseOptions(
      baseUrl: EnvironmentConfig.baseUrl,
      responseType: ResponseType.bytes,
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 120),
    ),
  );
}

/// Dio terpisah untuk unggahan: jawabannya JSON biasa.
Dio _dioFormData() {
  return Dio(
    BaseOptions(
      baseUrl: EnvironmentConfig.baseUrl,
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 120),
    ),
  );
}

/// Unduh riwayat pengajuan top-up (xlsx atau csv).
///
/// Server membalas berkas biner langsung, bukan amplop JSON, jadi ini memakai
/// Dio sendiri tanpa interceptor.
Future<Uint8List> kantinTopupUnduhRiwayat({
  required String key,
  required String format,
  String status = '',
  String dari = '',
  String sampai = '',
  String cari = '',
}) async {
  try {
    final res = await _dioBiner().get<List<int>>(
      _alamatTopup,
      queryParameters: {
        'key': key,
        'act': 'ekspor',
        'format': format,
        'status': status,
        'dari': dari,
        'sampai': sampai,
        'cari': cari,
      },
    );
    return _pastikanBerkas(res.data);
  } on DioException catch (e) {
    throw TopupBerkasException(_pesanDio(e));
  }
}

/// Unduh template ACC (.xlsx) berisi pengajuan yang masih menunggu.
Future<Uint8List> kantinTopupUnduhTemplate({
  required String key,
  String format = 'xlsx',
}) async {
  try {
    final res = await _dioBiner().get<List<int>>(
      _alamatTopup,
      queryParameters: {'key': key, 'act': 'template', 'format': format},
    );
    return _pastikanBerkas(res.data);
  } on DioException catch (e) {
    throw TopupBerkasException(_pesanDio(e));
  }
}

/// Unggah berkas (.xlsx / .csv) berisi kolom Putusan untuk diproses server.
///
/// Server hanya memakai kolom Putusan, Alasan, dan Catatan Admin; nominal dan
/// nama selalu diambil dari database.
Future<TopupImporHasil> kantinTopupImpor({
  required String key,
  required Uint8List bytes,
  required String namaBerkas,
}) async {
  final form = FormData.fromMap({
    'key': key,
    'act': 'import',
    'berkas': MultipartFile.fromBytes(bytes, filename: namaBerkas),
  });
  dynamic body;
  try {
    final res = await _dioFormData().post<dynamic>(_alamatTopup, data: form);
    body = res.data;
  } on DioException catch (e) {
    throw TopupBerkasException(_pesanDio(e));
  }
  if (body is String) {
    try {
      body = jsonDecode(body);
    } catch (_) {
      body = null;
    }
  }
  if (body is Map) {
    final peta = Map<String, dynamic>.from(body);
    final errCode = '${peta['errCode'] ?? ''}';
    if (errCode.isNotEmpty && errCode != '01') {
      throw TopupBerkasException(
        '${peta['msg'] ?? 'Berkas gagal diproses server.'}',
      );
    }
    final data = peta['data'];
    if (data is Map) {
      return TopupImporHasil.fromJson(Map<String, dynamic>.from(data));
    }
    return TopupImporHasil.fromJson(peta);
  }
  throw const TopupBerkasException('Respons server tidak dapat dibaca.');
}

/// Pastikan yang diterima memang berkas, bukan amplop JSON error.
Uint8List _pastikanBerkas(List<int>? data) {
  if (data == null || data.isEmpty) {
    throw const TopupBerkasException(
      'Server tidak mengirim berkas. Coba lagi sebentar.',
    );
  }
  final bytes = data is Uint8List ? data : Uint8List.fromList(data);
  final cuplikan = utf8.decode(
    bytes.length > 300 ? bytes.sublist(0, 300) : bytes,
    allowMalformed: true,
  ).trimLeft();
  if (cuplikan.startsWith('{')) {
    var pesan = 'Gagal mengunduh berkas dari server.';
    try {
      final j = jsonDecode(utf8.decode(bytes, allowMalformed: true));
      if (j is Map && '${j['msg'] ?? ''}'.isNotEmpty) pesan = '${j['msg']}';
    } catch (_) {
      pesan = 'Gagal mengunduh berkas dari server.';
    }
    throw TopupBerkasException(pesan);
  }
  return bytes;
}

/// Pesan error Dio yang enak dibaca pengguna.
String _pesanDio(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'Server tidak merespons. Periksa koneksi lalu coba lagi.';
    case DioExceptionType.connectionError:
      return 'Gagal terhubung ke server. Periksa koneksi lalu coba lagi.';
    default:
      break;
  }
  final data = e.response?.data;
  if (data is Map) {
    final msg = data['msg'];
    if (msg != null && '$msg'.trim().isNotEmpty) return '$msg'.trim();
  }
  if (data is String && data.trim().isNotEmpty && data.length < 300) {
    return data.trim();
  }
  return 'Gagal terhubung ke server. Periksa koneksi lalu coba lagi.';
}
