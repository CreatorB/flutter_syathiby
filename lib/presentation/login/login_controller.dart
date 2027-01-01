import 'dart:async';

import 'package:dio/dio.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/presentation/home/fetch_presence_controller.dart';
import 'package:syathiby/models/service_injection.dart';
import 'package:syathiby/models/user/login.dart';
import 'package:syathiby/res/strings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:syathiby/routing/app_router.dart';
import 'package:syathiby/utils/rest_exception.dart';

part 'login_controller.g.dart';

@riverpod
class LoginController extends _$LoginController {
  @override
  FutureOr<void> build() async {
    // Return initial state
  }

  Future<void> login({
    required String phoneNumber,
    required String password,
    bool rememberMe = false,
  }) async {
    state = const AsyncLoading();

    try {
      final loginResult =
          await ref.read(userServiceProvider).login(phoneNumber, password);

      final loginData = loginResult.firstOrNull;
      if (loginData != null) {
        await _saveSession(loginData);
        await _saveCredentials(phoneNumber, loginData, rememberMe);

        state = const AsyncData(null);

        ref.invalidate(goRouterProvider);
      } else {
        throw Exception('Data pengguna tidak ditemukan setelah login.');
      }
    } catch (e, st) {
      if (e is RestException) {
        print("========================================");
        print("🔴 LOGIC ERROR DARI SERVER:");
        print(
            "MSG: ${e.message}");
        print("CODE: ${e.errorCode}");
        print("========================================");
      }
      else if (e is DioException) {
        print("🔴 DIO ERROR: ${e.message}");
        if (e.error is RestException) {
          final restErr = e.error as RestException;
          print("🔴 ISI REST EXCEPTION: ${restErr.message}");
        }
      }
      state = AsyncError(e, st);
    }
  }

  /// Memulihkan sesi dari token sesi yang tersimpan saat "Ingat Saya" aktif.
  ///
  /// Token sesi adalah satu-satunya kredensial yang disimpan di perangkat --
  /// kata sandi tidak pernah ditulis ke penyimpanan lokal. Token itu
  /// divalidasi ke server lewat `profile/dataaccount.php`; kalau server tidak
  /// mengenalinya (akun dihapus, sesi dicabut), token dibuang dan pengguna
  /// diminta masuk dengan kata sandi lagi.
  Future<bool> restoreSession() async {
    final pref = ref.read(sharedPreferencesHelperProvider);
    final stored = pref.getObject<Map<String, dynamic>>(AppConstant.keySavedSession);
    final token = (stored?['key'] ?? '').toString().trim();

    if (token.isEmpty || token == 'null') {
      return false;
    }

    try {
      final profile = await ref.read(userServiceProvider).getProfile(token);
      if (profile.isEmpty) {
        await _clearSavedSession();
        return false;
      }
    } catch (_) {
      await _clearSavedSession();
      return false;
    }

    await pref.setObject(AppConstant.keyLoginSession, stored);
    ref.invalidate(goRouterProvider);
    return true;
  }

  Future<void> _saveSession(Login login) async {
    final pref = ref.read(sharedPreferencesHelperProvider);
    await pref.setObject(AppConstant.keyLoginSession, login.toJson());
    // Tidak di-await supaya login tidak tertahan menunggu token FCM.
    unawaited(
      ref.read(fcmTokenSyncProvider.notifier).sync(key: login.key, force: true),
    );
  }

  /// Menyimpan kredensial "Ingat Saya".
  ///
  /// Yang disimpan: nomor HP (untuk isi form) dan sesi berisi token sesi.
  /// Yang TIDAK disimpan: kata sandi. Backend tidak menyediakan refresh
  /// token, jadi token sesi adalah batasnya -- token itu tetap berlaku di
  /// server sampai sesi dicabut, dan tidak ada cara memperpanjangnya dari
  /// sisi aplikasi.
  Future<void> _saveCredentials(
    String phone,
    Login login,
    bool rememberMe,
  ) async {
    final pref = ref.read(sharedPreferencesHelperProvider);
    await pref.remove(AppConstant.keySavedPasswordLegacy);
    if (rememberMe) {
      await pref.setString(AppConstant.keyRememberMe, 'true');
      await pref.setString(AppConstant.keySavedPhone, phone);
      await pref.setObject(AppConstant.keySavedSession, login.toJson());
    } else {
      await pref.remove(AppConstant.keyRememberMe);
      await pref.remove(AppConstant.keySavedPhone);
      await pref.remove(AppConstant.keySavedSession);
    }
  }

  Future<void> _clearSavedSession() async {
    final pref = ref.read(sharedPreferencesHelperProvider);
    await pref.remove(AppConstant.keySavedSession);
    await pref.remove(AppConstant.keyRememberMe);
  }
}
