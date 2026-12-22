import 'dart:async';

import 'package:dio/dio.dart';

class ApiFallback {
  const ApiFallback._();

  static bool isConnectionFailure(Object? error) {
    if (error is TimeoutException) return true;
    if (error is! DioException) return false;
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return true;
      case DioExceptionType.unknown:
        return error.response == null;
      case DioExceptionType.badCertificate:
      case DioExceptionType.badResponse:
      case DioExceptionType.cancel:
        return false;
    }
  }

  static Future<String?> pilihCadangan({
    required List<String> kandidat,
    required Future<bool> Function(String url) bisaDijangkau,
  }) async {
    for (final url in kandidat) {
      try {
        if (await bisaDijangkau(url)) return url;
      } catch (_) {
        continue;
      }
    }
    return null;
  }
}
