import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:syathiby/utils/rest_exception.dart';

const String polaPesanSesiTidakValid = 'user not found';

const List<String> endpointKredensial = [
  'profile/login.php',
  'profile/forgetpassword.php',
  'profile/signup.php',
];

class SesiTidakValidException extends RestException {
  SesiTidakValidException(super.message, super.errorCode);
}

dynamic _bodyDinamis(dynamic body) {
  if (body is String) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }
  return body;
}

bool _pesanSesiTidakValid(String? pesan) =>
    pesan != null && pesan.toLowerCase().contains(polaPesanSesiTidakValid);

bool _pathKredensial(String? path) {
  if (path == null) return false;
  final bawah = path.toLowerCase();
  return endpointKredensial.any(bawah.contains);
}

bool isSesiTidakValidBody(
  dynamic body, {
  String? path,
  bool butuhData = false,
}) {
  if (_pathKredensial(path)) return false;
  final isi = _bodyDinamis(body);
  if (isi is! Map) return false;
  final map = Map<String, dynamic>.from(isi);
  if (_pesanSesiTidakValid(map['msg']?.toString())) return true;
  if (!butuhData) return false;
  if (map['errCode']?.toString() != '01') return false;
  return !map.containsKey('data');
}

bool isSesiTidakValidError(Object? error) {
  if (error is DioException) {
    if (error.error is SesiTidakValidException) return true;
    return isSesiTidakValidBody(
      error.response?.data,
      path: error.requestOptions.path,
    );
  }
  if (error is SesiTidakValidException) return true;
  if (error is RestException) return _pesanSesiTidakValid(error.message);
  return false;
}
