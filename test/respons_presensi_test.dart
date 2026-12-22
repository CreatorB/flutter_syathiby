import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syathiby/models/slip/absent.dart';
import 'package:syathiby/utils/response_interceptor.dart';

class _BalasJson implements HttpClientAdapter {
  final String body;

  _BalasJson(this.body);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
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

void main() {
  const bodyPresensi = '{"status":"late","errCode":"01","msg":"Success",'
      '"staff":"089999990801","date":"2026-12-22"}';

  test('respons presensi tanpa field data diteruskan ke pemanggil', () async {
    final dio = Dio();
    dio.interceptors.add(ResponseInterceptor());
    dio.httpClientAdapter = _BalasJson(bodyPresensi);

    final res = await dio.get<dynamic>(
      'http://192.168.50.100/aplikasi/geten/attendance/presencenormal.php',
    );

    expect(res.data, isA<Map<String, dynamic>>());
    final map = res.data as Map<String, dynamic>;
    expect(map['status'], 'late');
    expect(map['errCode'], '01');
  });

  test('respons presensi dibaca jadi model Absent', () {
    final absen = Absent.fromJson(const {
      'status': 'late',
      'errCode': '01',
      'msg': 'Success',
      'staff': '089999990801',
      'date': '2026-12-22',
    });

    expect(absen.status, 'late');
    expect(absen.errCode, '01');
    expect(absen.msg, 'Success');
  });
}
