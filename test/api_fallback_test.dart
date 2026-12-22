import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/services/api_fallback.dart';

class _GagalMenerjemahkanAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
      error: Exception('server mati'),
    );
  }

  @override
  void close({bool force = false}) {}
}

class _JawabAdapter implements HttpClientAdapter {
  final int status;

  _JawabAdapter([this.status = 200]);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      'ok',
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.textPlainContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('ApiFallback.isLocalUrl', () {
    test('alamat LAN dianggap lokal', () {
      expect(ApiFallback.isLocalUrl('http://192.168.50.100/aplikasi/geten/'), isTrue);
      expect(ApiFallback.isLocalUrl('http://10.0.0.5/geten/'), isTrue);
      expect(ApiFallback.isLocalUrl('http://172.20.1.4/geten/'), isTrue);
      expect(ApiFallback.isLocalUrl('http://localhost:8090/'), isTrue);
      expect(ApiFallback.isLocalUrl('http://127.0.0.1:8090/'), isTrue);
    });

    test('alamat publik bukan lokal', () {
      expect(
        ApiFallback.isLocalUrl('https://aplikasi.syathiby.id/geten/'),
        isFalse,
      );
      expect(ApiFallback.isLocalUrl('https://aplikasidev.syathiby.id/geten/'), isFalse);
      expect(ApiFallback.isLocalUrl('https://aplikasi.syathiby.id'), isFalse);
    });
  });

  group('ApiFallback.linkBaseDari', () {
    test('memotong path API jadi asal', () {
      expect(
        ApiFallback.linkBaseDari('https://aplikasi.syathiby.id/geten/'),
        'https://aplikasi.syathiby.id',
      );
      expect(
        ApiFallback.linkBaseDari('http://192.168.50.100/aplikasi/geten/'),
        'http://192.168.50.100',
      );
    });
  });

  group('ApiFallback.serverDijangkau', () {
    test('server yang menjawab dianggap terjangkau', () async {
      final dio = Dio();
      dio.httpClientAdapter = _JawabAdapter(200);
      expect(await ApiFallback.serverDijangkau('http://192.168.50.100/', dio: dio), isTrue);
    });

    test('server yang menolak koneksi dianggap tidak terjangkau', () async {
      final dio = Dio();
      dio.httpClientAdapter = _GagalMenerjemahkanAdapter();
      expect(await ApiFallback.serverDijangkau('http://192.168.50.100/', dio: dio), isFalse);
    });

    test('server yang jawab error 500 tetap dianggap terjangkau', () async {
      final dio = Dio();
      dio.httpClientAdapter = _JawabAdapter(500);
      expect(await ApiFallback.serverDijangkau('http://192.168.50.100/', dio: dio), isTrue);
    });
  });
}
