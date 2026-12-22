import 'package:syathiby/main.dart'; // To access globalPrefs
import 'package:syathiby/res/flavor_config.dart';

/// Environment configuration with runtime override support
/// 
/// Default values come from FlavorConfig (flavor-based)
/// Users can override via app settings (long-press logo)
class EnvironmentConfig {
  static const String _keyBaseUrl = 'debug_base_url';
  static const String _keyLinkBase = 'debug_link_base';

  /// Get base API URL
  /// Priority: Runtime override > Flavor config
  static String get baseUrl {
    return globalPrefs?.getString(_keyBaseUrl) ?? FlavorConfig.apiUrl;
  }

  /// Get link base URL
  /// Priority: Runtime override > Flavor config
  static String get linkBase {
    return globalPrefs?.getString(_keyLinkBase) ?? FlavorConfig.linkBase;
  }

  static List<String> get alternateBaseUrls {
    if (FlavorConfig.currentFlavor == 'staging') return const [];
    return FlavorConfig.apiUrlAlternates;
  }

  static String? get alternateBaseUrl =>
      alternateBaseUrls.isEmpty ? null : alternateBaseUrls.first;

  static bool isLocalUrl(String url) {
    final normalized = url.toLowerCase();
    final host = Uri.tryParse(normalized)?.host ?? normalized;

    if (host == 'localhost' || host == '127.0.0.1') return true;
    if (host.startsWith('192.168.')) return true;
    if (host.startsWith('10.')) return true;
    if (RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.').hasMatch(host)) return true;

    return false;
  }

  /// Check if current environment is local/development
  static bool get isLocalEnvironment {
    final normalizedUrl = baseUrl.toLowerCase();
    final uri = Uri.tryParse(normalizedUrl);
    final host = uri?.host ?? normalizedUrl;

    if (host == 'localhost' || host == '127.0.0.1') return true;
    if (host.startsWith('192.168.')) return true;
    if (host.startsWith('10.')) return true;
    if (RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.').hasMatch(host)) return true;

    return false;
  }

  /// True kalau aplikasi memakai server staging (aplikasidev.syathiby.id).
  /// dipakai untuk menampilkan debug banner Flutter di build staging.
  static bool get isStagingEnvironment {
    final normalizedUrl = baseUrl.toLowerCase();
    final host = Uri.tryParse(normalizedUrl)?.host ?? normalizedUrl;
    return host.startsWith('aplikasidev.');
  }

  /// Get environment label for display
  static String get environmentLabel {
    if (isLocalEnvironment) return 'LOCAL';
    if (isStagingEnvironment) return 'STAGING';
    return 'PROD';
  }

  /// Get current flavor name
  static String get flavorName => FlavorConfig.flavorName;

  /// Update runtime configuration
  /// Pass empty string or null to remove override
  static Future<void> updateConfig({
    required String? baseUrl,
    required String? linkBase,
  }) async {
    if (globalPrefs == null) return;
    
    if (baseUrl != null && baseUrl.isNotEmpty) {
      await globalPrefs!.setString(_keyBaseUrl, baseUrl);
    } else {
      await globalPrefs!.remove(_keyBaseUrl);
    }

    if (linkBase != null && linkBase.isNotEmpty) {
      await globalPrefs!.setString(_keyLinkBase, linkBase);
    } else {
      await globalPrefs!.remove(_keyLinkBase);
    }
  }

  /// Reset to flavor default configuration
  static Future<void> reset() async {
    if (globalPrefs == null) return;
    await globalPrefs!.remove(_keyBaseUrl);
    await globalPrefs!.remove(_keyLinkBase);
  }
}
