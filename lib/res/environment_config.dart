import 'package:syathiby/main.dart'; // To access globalPrefs
import 'package:syathiby/res/flavor_config.dart';
import 'package:syathiby/services/api_fallback.dart';

/// Environment configuration with runtime override support
///
/// Default values come from FlavorConfig (flavor-based)
/// Users can override via app settings (long-press logo)
class EnvironmentConfig {
  static const String _keyBaseUrl = 'debug_base_url';
  static const String _keyLinkBase = 'debug_link_base';

  static String? _sesiBaseUrl;
  static String? _sesiLinkBase;

  /// Get base API URL
  /// Priority: Session override > Runtime override > Flavor config
  static String get baseUrl {
    return _sesiBaseUrl ??
        globalPrefs?.getString(_keyBaseUrl) ??
        FlavorConfig.apiUrl;
  }

  /// Get link base URL
  /// Priority: Session override > Runtime override > Flavor config
  static String get linkBase {
    return _sesiLinkBase ??
        globalPrefs?.getString(_keyLinkBase) ??
        FlavorConfig.linkBase;
  }

  static bool get pakaiServerSesi => _sesiBaseUrl != null;

  static void setServerSesi({String? baseUrl, String? linkBase}) {
    _sesiBaseUrl = baseUrl;
    _sesiLinkBase = linkBase;
  }

  static void resetServerSesi() {
    _sesiBaseUrl = null;
    _sesiLinkBase = null;
  }

  static List<String> get alternateBaseUrls {
    if (FlavorConfig.currentFlavor == 'staging') return const [];
    return FlavorConfig.apiUrlAlternates;
  }

  static String? get alternateBaseUrl =>
      alternateBaseUrls.isEmpty ? null : alternateBaseUrls.first;

  /// Check if current environment is local/development
  static bool get isLocalEnvironment => ApiFallback.isLocalUrl(baseUrl);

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
