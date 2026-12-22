import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/main.dart' as app;
import 'package:syathiby/presentation/setting/account_controller.dart';
import 'package:syathiby/res/environment_config.dart';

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

class _JawabAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      'ok',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.textPlainContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<ProviderContainer> siapkanContainer({required String baseUrlAwal}) async {
  SharedPreferences.setMockInitialValues({'debug_base_url': baseUrlAwal});
  app.globalPrefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      alternateBaseUrlProvider.overrideWithValue(
        'https://aplikasi.syathiby.id/geten/',
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('server lokal mati: aplikasi pindah ke server produksi', () async {
    final container = await siapkanContainer(
      baseUrlAwal: 'http://192.168.50.100/aplikasi/geten/',
    );
    final probe = Dio();
    probe.httpClientAdapter = _GagalMenerjemahkanAdapter();

    final pindah = await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(pindah, isTrue);
    expect(
      EnvironmentConfig.baseUrl,
      'https://aplikasi.syathiby.id/geten/',
    );
    expect(
      container.read(dioProvider).options.baseUrl,
      'https://aplikasi.syathiby.id/geten/',
    );
  });

  test('server lokal hidup: tidak pindah server', () async {
    final container = await siapkanContainer(
      baseUrlAwal: 'http://192.168.50.100/aplikasi/geten/',
    );
    final probe = Dio();
    probe.httpClientAdapter = _JawabAdapter();

    final pindah = await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(pindah, isFalse);
    expect(EnvironmentConfig.baseUrl, 'http://192.168.50.100/aplikasi/geten/');
  });

  test('server utama bukan jaringan lokal: tidak ada fallback sama sekali', () async {
    final container = await siapkanContainer(
      baseUrlAwal: 'https://aplikasi.syathiby.id/geten/',
    );
    final probe = Dio();
    probe.httpClientAdapter = _GagalMenerjemahkanAdapter();

    final pindah = await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(pindah, isFalse);
    expect(EnvironmentConfig.baseUrl, 'https://aplikasi.syathiby.id/geten/');
  });
}
