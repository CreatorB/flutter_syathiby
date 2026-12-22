import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/models/service_injection.dart';
import 'package:syathiby/models/slip/absent.dart';
import 'package:syathiby/models/user/user_service.dart';
import 'package:syathiby/presentation/setting/account_controller.dart';
import 'package:syathiby/presentation/setting/presence_type.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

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
      error: Exception('server utama mati'),
    );
  }

  @override
  void close({bool force = false}) {}
}

class _BerhasilAdapter implements HttpClientAdapter {
  final Map<String, String> bodyPerPath;

  _BerhasilAdapter(this.bodyPerPath);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final isi = bodyPerPath[options.path] ?? '{}';
    return ResponseBody.fromString(
      isi,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(String baseUrl, HttpClientAdapter adapter) {
  final dio = Dio();
  dio.httpClientAdapter = adapter;
  dio.options.baseUrl = baseUrl;
  dio.options.headers['content-Type'] = 'application/json';
  return dio;
}

void main() {
  test('absen by lokasi tetap tercatat saat server utama mati', () async {
    final container = ProviderContainer(
      overrides: [
        alternateBaseUrlProvider.overrideWithValue('https://aplikasi.syathiby.id/geten/'),
        userServiceProvider.overrideWithValue(
          UserService(_dio('http://192.168.50.100/aplikasi/geten/', _GagalMenerjemahkanAdapter())),
        ),
        userServiceCadanganProvider.overrideWithValue(
          UserService(
            _dio(
              'https://aplikasi.syathiby.id/geten/',
              _BerhasilAdapter({
                'attendance/presencenormal.php': jsonEncode({
                  'status': 'true',
                  'errCode': '01',
                  'msg': 'Berhasil',
                }),
              }),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final hasil = await container
        .read(accountControllerProvider.notifier)
        .presence(
          key: 'kunci-uji',
          latitude: -6.3,
          longitude: 106.8,
          mock: false,
          locationPresenceName: '1',
          presenceType: PresenceType.normal,
        );

    expect(hasil?.status, 'true');
    expect(container.read(serverCadanganProvider), isTrue);
  });

  test('server utama hidup: tidak ada fallback', () async {
    final container = ProviderContainer(
      overrides: [
        alternateBaseUrlProvider.overrideWithValue('https://aplikasi.syathiby.id/geten/'),
        userServiceProvider.overrideWithValue(
          UserService(
            _dio(
              'https://aplikasi.syathiby.id/geten/',
              _BerhasilAdapter({
                'attendance/presencenormal.php': jsonEncode({
                  'status': 'true',
                  'errCode': '01',
                  'msg': 'Berhasil',
                }),
              }),
            ),
          ),
        ),
        userServiceCadanganProvider.overrideWithValue(
          UserService(_dio('https://aplikasi.syathiby.id/geten/', _GagalMenerjemahkanAdapter())),
        ),
      ],
    );
    addTearDown(container.dispose);

    final hasil = await container
        .read(accountControllerProvider.notifier)
        .presence(
          key: 'kunci-uji',
          latitude: -6.3,
          longitude: 106.8,
          mock: false,
          locationPresenceName: '1',
          presenceType: PresenceType.normal,
        );

    expect(hasil?.status, 'true');
    expect(container.read(serverCadanganProvider), isFalse);
  });

  test('server utama dan cadangan mati: error diteruskan', () async {
    final container = ProviderContainer(
      overrides: [
        alternateBaseUrlProvider.overrideWithValue('https://aplikasi.syathiby.id/geten/'),
        userServiceProvider.overrideWithValue(
          UserService(_dio('http://192.168.50.100/aplikasi/geten/', _GagalMenerjemahkanAdapter())),
        ),
        userServiceCadanganProvider.overrideWithValue(
          UserService(_dio('https://aplikasi.syathiby.id/geten/', _GagalMenerjemahkanAdapter())),
        ),
      ],
    );
    addTearDown(container.dispose);

    final hasil = await container
        .read(accountControllerProvider.notifier)
        .presence(
          key: 'kunci-uji',
          latitude: -6.3,
          longitude: 106.8,
          mock: false,
          locationPresenceName: '1',
          presenceType: PresenceType.normal,
        );

    expect(hasil, isNull);
    expect(container.read(serverCadanganProvider), isFalse);
  });
}
