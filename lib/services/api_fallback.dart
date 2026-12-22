import 'package:dio/dio.dart';

class ApiFallback {
  const ApiFallback._();

  static bool isLocalUrl(String url) {
    final normalized = url.toLowerCase();
    final host = Uri.tryParse(normalized)?.host ?? normalized;

    if (host == 'localhost' || host == '127.0.0.1') return true;
    if (host.startsWith('192.168.')) return true;
    if (host.startsWith('10.')) return true;
    if (RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.').hasMatch(host)) return true;

    return false;
  }

  static String linkBaseDari(String apiUrl) {
    final uri = Uri.tryParse(apiUrl);
    if (uri == null || uri.host.isEmpty) return apiUrl;
    return '${uri.scheme}://${uri.authority}';
  }

  static Future<bool> serverDijangkau(
    String baseUrl, {
    Dio? dio,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final client = dio ?? Dio();
    client.options.connectTimeout = timeout;
    client.options.receiveTimeout = timeout;
    try {
      await client.get<void>(
        baseUrl,
        options: Options(
          responseType: ResponseType.plain,
          validateStatus: (status) => status != null,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
