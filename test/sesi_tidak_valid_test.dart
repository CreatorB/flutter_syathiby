import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/generated/l10n.dart';
import 'package:syathiby/presentation/home/fetch_presence_controller.dart';
import 'package:syathiby/res/flavor_config.dart';
import 'package:syathiby/res/strings.dart';
import 'package:syathiby/routing/app_router.dart';
import 'package:syathiby/utils/device_info_interceptor.dart';
import 'package:syathiby/utils/response_interceptor.dart';
import 'package:syathiby/utils/sesi_tidak_valid.dart';

const String _bodySesiTidakValid =
    '{"status":"true","errCode":"00","msg":"User Not Found"}';

const String _bodyProfilValid =
    '{"status":"true","errCode":"01","msg":"Success","data":['
    '{"full_name":"Uji Staff","phone_number":"081234567890",'
    '"key":"token-sesi-uji-123","level":"staff","position":"-",'
    '"name_store":"-","date":"2027-01-01","absensi":"-"}]}';

const String _bodyKeberadaanValid =
    '{"status":"true","errCode":"01","msg":"Success","data":['
    '{"absen":"0","workhour":"-","level":"staff","name_store":"-"}]}';

const String _bodyTidakifikasi =
    '{"status":"true","errCode":"01","msg":"Success","unread":0}';

class _AdapterSesi implements HttpClientAdapter {
  _AdapterSesi({required this.sesiTidakValid});

  final bool sesiTidakValid;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    String body;
    if (path.contains('dataaccount.php')) {
      body = sesiTidakValid ? _bodySesiTidakValid : _bodyProfilValid;
    } else if (path.contains('detailstore.php')) {
      body = sesiTidakValid ? _bodySesiTidakValid : _bodyKeberadaanValid;
    } else if (path.contains('notifikasi/unread.php')) {
      body = _bodyTidakifikasi;
    } else {
      body = '{"status":"true","errCode":"01","msg":"Success","data":[]}';
    }
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeFcmTokenSync extends FcmTokenSync {
  @override
  Future<void> sync({String? key, bool force = false}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const tokenSesi = 'token-sesi-uji-123';
  const nomorHp = '081234567890';

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
    PackageInfo.setMockInitialValues(
      appName: 'Syathiby',
      packageName: 'id.syathiby.app',
      version: '1.0.16',
      buildNumber: '16',
      buildSignature: '',
      installerStore: 'test',
    );
  });

  Dio buatDioUji({required bool sesiTidakValid}) {
    final dio = Dio();
    dio.interceptors.add(DeviceInfoInterceptor());
    dio.interceptors.add(ResponseInterceptor());
    dio.options.headers['content-Type'] = 'application/json';
    dio.options.baseUrl = FlavorConfig.apiUrl;
    dio.httpClientAdapter = _AdapterSesi(sesiTidakValid: sesiTidakValid);
    return dio;
  }

  Future<ProviderContainer> pumpAplikasi(
    WidgetTester tester, {
    required bool sesiTidakValid,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      AppConstant.keyLoginSession:
          '{"key":"$tokenSesi","user":"$nomorHp","level":"staff"}',
    });
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        dioProvider.overrideWithValue(buatDioUji(sesiTidakValid: sesiTidakValid)),
        fcmTokenSyncProvider.overrideWith(_FakeFcmTokenSync.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, child) => MaterialApp.router(
            routerConfig: ref.watch(goRouterProvider),
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.delegate.supportedLocales,
            theme: ThemeData.light(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return container;
  }

  Future<void> pumpSampaiLokasi(
    WidgetTester tester,
    ProviderContainer container,
    String lokasi,
  ) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      final uri = container
          .read(goRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri;
      if (uri.path == lokasi) {
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        return;
      }
    }
  }

  test('respons login yang gagal bukan tanda sesi tidak valid', () {
    expect(
      isSesiTidakValidBody(
        <String, dynamic>{
          'status': 'true',
          'errCode': '00',
          'msg': 'Kata sandi salah. Gunakan tombol "Lupa Password?"',
        },
        path: 'profile/login.php',
      ),
      isFalse,
    );
    expect(
      isSesiTidakValidBody(
        <String, dynamic>{
          'status': 'true',
          'errCode': '00',
          'msg': 'User Not Found',
        },
        path: 'profile/dataaccount.php',
      ),
      isTrue,
    );
    expect(
      isSesiTidakValidBody(
        <String, dynamic>{
          'status': 'true',
          'errCode': '01',
          'msg': 'Success',
        },
        path: 'profile/dataaccount.php',
        butuhData: true,
      ),
      isTrue,
    );
  });

  testWidgets(
      'server tidak mengenal kunci sesi: pengguna dikembalikan ke layar login',
      (tester) async {
    final container = await pumpAplikasi(tester, sesiTidakValid: true);
    await pumpSampaiLokasi(tester, container, '/auth/login');

    expect(find.text('Gagal memuat data'), findsNothing);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Ingat Saya'), findsOneWidget);

    final prefs = container.read(sharedPreferencesHelperProvider);
    expect(prefs.getString(AppConstant.keyLoginSession), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  testWidgets('respons normal: dashboard tetap tampil', (tester) async {
    final container = await pumpAplikasi(tester, sesiTidakValid: false);
    await pumpSampaiLokasi(tester, container, '/');

    expect(find.text('Gagal memuat data'), findsNothing);
    expect(find.text('Uji Staff'), findsWidgets);
    expect(find.text('Masuk'), findsNothing);

    final prefs = container.read(sharedPreferencesHelperProvider);
    expect(prefs.getString(AppConstant.keyLoginSession), isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
