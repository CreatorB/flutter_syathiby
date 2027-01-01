import 'package:syathiby/res/environment_config.dart';

abstract class AppConstant {
  //    rename setAppName --targets ios,android --value "Syathiby"
  static String get appName =>
      EnvironmentConfig.isLocalEnvironment ? 'Syathiby LOCAL' : 'Syathiby';
  static const String youtubeChannelName = 'Syathiby';
  static String get teachingPlannerUrl => '${EnvironmentConfig.linkBase}/rpp/';
  static const String keyLoginSession = 'login_session';
  static const String keyUserSession = 'user_session';
  static const String keyDeviceToken = 'device_token';
  // Token FCM terakhir yang berhasil dikirim ke server, per key sesi.
  static const String keyFcmSyncedPrefix = 'fcm_synced_';
  // Kunci VAPID (Web Push certificate) project Firebase `syathiby-1345121`.
  // Diberikan saat build: --dart-define=FCM_VAPID_KEY=<kunci publik>.
  // Kosong = push notifikasi browser belum aktif; sisa fitur tetap normal.
  static const String vapidKey = String.fromEnvironment('FCM_VAPID_KEY');
  static const String keyRememberMe = 'remember_me';
  static const String keySavedPhone = 'saved_phone';
  // Sesi yang disimpan saat "Ingat Saya" aktif: berisi token sesi (key) dan
  // data akun, BUKAN kata sandi. Kata sandi tidak pernah disimpan di perangkat.
  static const String keySavedSession = 'saved_session';
  // Kunci lama: masih dipakai oleh versi aplikasi sebelum 1 Jan 2027 untuk
  // menyimpan kata sandi polos. Dibaca lalu dihapus supaya tidak ada kata
  // sandi plaintext yang tertinggal di perangkat.
  static const String keySavedPasswordLegacy = 'saved_password';
  static const String keyMurottalSurahSelected = 'murottal_surah_selected';
  static const String keyMurottalAyahSelected = 'murottal_ayah_selected';
  static const String keyLastReadAyah = 'last_read_ayah';
  static const String keybookmarkAyah = 'bookmark_ayah';
  // URL
  static String get storeUrl => '${EnvironmentConfig.baseUrl}store/';
  static String get aboutUrl => '${EnvironmentConfig.baseUrl}pages/about.php';
  static String get termUrl => '${EnvironmentConfig.baseUrl}pages/term.php';
  static String get privacyUrl => '${EnvironmentConfig.baseUrl}pages/privacy.php';
  static String get premiumUrl => '${EnvironmentConfig.baseUrl}pages/premium.php?key=';
  static String get newsUrl => '${EnvironmentConfig.baseUrl}pages/news.php';
  static const String qiblaFinderUrl =
      'https://qiblafinder.withgoogle.com/intl/id/onboarding';

}
