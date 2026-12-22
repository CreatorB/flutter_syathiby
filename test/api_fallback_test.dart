import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/services/api_fallback.dart';

void main() {
  group('ApiFallback.isConnectionFailure', () {
    test('koneksi ditolak = server tidak terjangkau', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/absen'),
        type: DioExceptionType.connectionError,
        error: Exception('koneksi ditolak'),
      );
      expect(ApiFallback.isConnectionFailure(error), isTrue);
    });

    test('timeout = server tidak terjangkau', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/absen'),
        type: DioExceptionType.connectionTimeout,
      );
      expect(ApiFallback.isConnectionFailure(error), isTrue);
    });

    test('unknown tanpa response = server tidak terjangkau', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/absen'),
        type: DioExceptionType.unknown,
      );
      expect(ApiFallback.isConnectionFailure(error), isTrue);
    });

    test('unknown dengan response = server terjangkau, bukan fallback', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/absen'),
        type: DioExceptionType.unknown,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/absen'),
          statusCode: 500,
        ),
      );
      expect(ApiFallback.isConnectionFailure(error), isFalse);
    });

    test('bad response dari server = bukan kegagalan koneksi', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '/absen'),
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/absen'),
          statusCode: 403,
        ),
      );
      expect(ApiFallback.isConnectionFailure(error), isFalse);
    });

    test('error biasa bukan DioException = bukan kegagalan koneksi', () {
      expect(ApiFallback.isConnectionFailure(Exception('lain')), isFalse);
      expect(ApiFallback.isConnectionFailure(null), isFalse);
    });
  });

  group('ApiFallback.pilihCadangan', () {
    test('memilih kandidat pertama yang terjangkau', () async {
      final hasil = await ApiFallback.pilihCadangan(
        kandidat: const ['http://a', 'http://b'],
        bisaDijangkau: (url) async => url == 'http://b',
      );
      expect(hasil, 'http://b');
    });

    test('null saat tidak ada kandidat', () async {
      final hasil = await ApiFallback.pilihCadangan(
        kandidat: const [],
        bisaDijangkau: (_) async => true,
      );
      expect(hasil, isNull);
    });

    test('null saat semua kandidat tidak terjangkau', () async {
      final hasil = await ApiFallback.pilihCadangan(
        kandidat: const ['http://a', 'http://b'],
        bisaDijangkau: (_) async => false,
      );
      expect(hasil, isNull);
    });

    test('kandidat yang melempar error dilewati', () async {
      final hasil = await ApiFallback.pilihCadangan(
        kandidat: const ['http://a', 'http://b'],
        bisaDijangkau: (url) async {
          if (url == 'http://a') throw Exception('gagal probe');
          return true;
        },
      );
      expect(hasil, 'http://b');
    });
  });
}
