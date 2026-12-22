import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/main.dart' as app;
import 'package:syathiby/presentation/setting/account_controller.dart';
import 'package:syathiby/presentation/setting/hasil_siapkan_server.dart';
import 'package:syathiby/presentation/setting/presence_type.dart';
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
      '{"errCode":"01"}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.textPlainContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _CatatAdapter implements HttpClientAdapter {
  final List<String> urlTercatat = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    urlTercatat.add(options.uri.toString());
    if (options.uri.path.endsWith('wificonfig.php')) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: Exception('server utama mati'),
      );
    }
    return ResponseBody.fromString(
      '{"status":"tepat","errCode":"01","msg":"ok"}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _baseLokal = 'http://192.168.50.100/aplikasi/geten/';
const _baseCadangan = 'https://aplikasi.syathiby.id/geten/';

Future<ProviderContainer> siapkanContainer({
  required String baseUrlAwal,
  String? alternate = 'https://aplikasi.syathiby.id/geten/',
  Dio? dio,
}) async {
  SharedPreferences.setMockInitialValues({'debug_base_url': baseUrlAwal});
  app.globalPrefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      alternateBaseUrlProvider.overrideWithValue(alternate),
      if (dio != null) dioProvider.overrideWithValue(dio),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  tearDown(() {
    EnvironmentConfig.resetServerSesi();
  });

  test('server lokal mati: aplikasi pindah ke server cadangan', () async {
    final container = await siapkanContainer(baseUrlAwal: _baseLokal);
    final probe = Dio();
    probe.httpClientAdapter = _GagalMenerjemahkanAdapter();

    final hasil = await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(hasil, HasilSiapkanServer.pindahServerCadangan);
    expect(EnvironmentConfig.baseUrl, _baseCadangan);
    expect(container.read(dioProvider).options.baseUrl, _baseCadangan);
  });

  test('server lokal hidup: tidak pindah server', () async {
    final container = await siapkanContainer(baseUrlAwal: _baseLokal);
    final probe = Dio();
    probe.httpClientAdapter = _JawabAdapter();

    final hasil = await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(hasil, HasilSiapkanServer.serverUtamaAktif);
    expect(EnvironmentConfig.baseUrl, _baseLokal);
    expect(container.read(dioProvider).options.baseUrl, _baseLokal);
  });

  test('server utama bukan jaringan lokal: tidak ada fallback sama sekali', () async {
    final container = await siapkanContainer(baseUrlAwal: _baseCadangan);
    final probe = Dio();
    probe.httpClientAdapter = _GagalMenerjemahkanAdapter();

    final hasil = await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(hasil, HasilSiapkanServer.serverUtamaAktif);
    expect(EnvironmentConfig.baseUrl, _baseCadangan);
  });

  test('server lokal mati tanpa server cadangan: diberi tahu', () async {
    final container = await siapkanContainer(
      baseUrlAwal: _baseLokal,
      alternate: null,
    );
    final probe = Dio();
    probe.httpClientAdapter = _GagalMenerjemahkanAdapter();

    final hasil = await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(hasil, HasilSiapkanServer.tanpaServerCadangan);
    expect(EnvironmentConfig.baseUrl, _baseLokal);
  });

  test('perpindahan tidak dikunci permanen di preferensi', () async {
    final container = await siapkanContainer(baseUrlAwal: _baseLokal);
    final probe = Dio();
    probe.httpClientAdapter = _GagalMenerjemahkanAdapter();

    await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);

    expect(app.globalPrefs?.getString('debug_base_url'), _baseLokal);
  });

  test('aplikasi yang dijalankan ulang kembali ke server lokal', () async {
    final container = await siapkanContainer(baseUrlAwal: _baseLokal);
    final probe = Dio();
    probe.httpClientAdapter = _GagalMenerjemahkanAdapter();

    await container
        .read(accountControllerProvider.notifier)
        .siapkanServerAbsensi(probe: probe);
    expect(EnvironmentConfig.baseUrl, _baseCadangan);

    EnvironmentConfig.resetServerSesi();
    expect(EnvironmentConfig.baseUrl, _baseLokal);
  });

  test('absensi: tepat satu tulisan, dikirim ke server cadangan', () async {
    final adapter = _CatatAdapter();
    final dio = Dio(BaseOptions(baseUrl: _baseLokal));
    dio.httpClientAdapter = adapter;
    final container = await siapkanContainer(
      baseUrlAwal: _baseLokal,
      dio: dio,
    );

    await container.read(accountControllerProvider.notifier).presence(
          key: 'kunci-uji',
          latitude: -6.2,
          longitude: 106.8,
          mock: false,
          locationPresenceName: '1',
          presenceType: PresenceType.normal,
        );

    final tulisan = adapter.urlTercatat
        .where((url) => !url.endsWith('wificonfig.php'))
        .toList();
    expect(tulisan.length, 1);
    expect(tulisan.first, startsWith('https://aplikasi.syathiby.id/geten/'));
  });
}
