import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/models/service_injection.dart';
import 'package:syathiby/models/user/login.dart';
import 'package:syathiby/models/user/user.dart';
import 'package:syathiby/models/user/user_service.dart';
import 'package:syathiby/presentation/home/fetch_presence_controller.dart';
import 'package:syathiby/presentation/login/login_controller.dart';
import 'package:syathiby/res/strings.dart';

class _FakeUserService implements UserService {
  _FakeUserService({required this.hasilLogin, this.hasilProfil = const []});

  final List<Login> hasilLogin;
  final List<User> hasilProfil;

  @override
  Future<List<Login>> login(String phoneNumber, String password) async =>
      hasilLogin;

  @override
  Future<List<User>> getProfile(String key) async => hasilProfil;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} tidak dipakai di test');
}

class _FakeFcmTokenSync extends FcmTokenSync {
  @override
  Future<void> sync({String? key, bool force = false}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sandiRahasia = 'SandiRahasia123';
  const nomorHp = '081234567890';
  const tokenSesi = 'token-sesi-uji-123';

  Future<SharedPreferences> preparePrefs(Map<String, Object> awal) async {
    SharedPreferences.setMockInitialValues(awal);
    return SharedPreferences.getInstance();
  }

  ProviderContainer buatContainer(
    SharedPreferences prefs,
    _FakeUserService service,
  ) {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        userServiceProvider.overrideWithValue(service),
        fcmTokenSyncProvider.overrideWith(_FakeFcmTokenSync.new),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('Ingat Saya menyimpan token sesi, bukan kata sandi polos', () async {
    final prefs = await preparePrefs({});
    final container = buatContainer(
      prefs,
      _FakeUserService(
        hasilLogin: [
          const Login(key: tokenSesi, user: nomorHp, level: 'staff'),
        ],
      ),
    );

    await container.read(loginControllerProvider.notifier).login(
          phoneNumber: nomorHp,
          password: sandiRahasia,
          rememberMe: true,
        );

    expect(prefs.getString(AppConstant.keyRememberMe), 'true');
    expect(prefs.getString(AppConstant.keySavedPhone), nomorHp);

    final sesiTersimpan = prefs.getString(AppConstant.keySavedSession);
    expect(sesiTersimpan, isNotNull);
    expect(sesiTersimpan, contains(tokenSesi));

    expect(prefs.getString(AppConstant.keySavedPasswordLegacy), isNull);
    for (final nilai in prefs.getKeys()) {
      expect(
        prefs.getString(nilai),
        isNot(contains(sandiRahasia)),
        reason: 'nilai "$nilai" tidak boleh memuat kata sandi polos',
      );
    }
  });

  test('tanpa Ingat Saya tidak ada kredensial yang tersimpan', () async {
    final prefs = await preparePrefs({});
    final container = buatContainer(
      prefs,
      _FakeUserService(
        hasilLogin: [
          const Login(key: tokenSesi, user: nomorHp, level: 'staff'),
        ],
      ),
    );

    await container.read(loginControllerProvider.notifier).login(
          phoneNumber: nomorHp,
          password: sandiRahasia,
        );

    expect(prefs.getString(AppConstant.keyRememberMe), isNull);
    expect(prefs.getString(AppConstant.keySavedPhone), isNull);
    expect(prefs.getString(AppConstant.keySavedSession), isNull);
    expect(prefs.getString(AppConstant.keySavedPasswordLegacy), isNull);
  });

  test('kata sandi polos versi lama dihapus dari penyimpanan lokal', () async {
    final prefs = await preparePrefs({
      AppConstant.keySavedPasswordLegacy: sandiRahasia,
      AppConstant.keyRememberMe: 'true',
      AppConstant.keySavedPhone: nomorHp,
    });
    final container = buatContainer(
      prefs,
      _FakeUserService(
        hasilLogin: [
          const Login(key: tokenSesi, user: nomorHp, level: 'staff'),
        ],
      ),
    );

    await container.read(loginControllerProvider.notifier).login(
          phoneNumber: nomorHp,
          password: sandiRahasia,
          rememberMe: true,
        );

    expect(prefs.getString(AppConstant.keySavedPasswordLegacy), isNull);
  });

  test('sesi tersimpan dipakai lagi tanpa kata sandi', () async {
    final prefs = await preparePrefs({
      AppConstant.keyRememberMe: 'true',
      AppConstant.keySavedPhone: nomorHp,
      AppConstant.keySavedSession:
          '{"key":"$tokenSesi","user":"$nomorHp","level":"staff"}',
    });
    final container = buatContainer(
      prefs,
      _FakeUserService(
        hasilLogin: const [],
        hasilProfil: [const User(fullName: 'Uji', phoneNumber: nomorHp)],
      ),
    );

    final pulih = await container
        .read(loginControllerProvider.notifier)
        .restoreSession();

    expect(pulih, isTrue);
    final sesiAktif = prefs.getString(AppConstant.keyLoginSession);
    expect(sesiAktif, contains(tokenSesi));
  });

  test('token sesi yang tidak dikenal server dibuang', () async {
    final prefs = await preparePrefs({
      AppConstant.keyRememberMe: 'true',
      AppConstant.keySavedPhone: nomorHp,
      AppConstant.keySavedSession:
          '{"key":"$tokenSesi","user":"$nomorHp","level":"staff"}',
    });
    final container = buatContainer(
      prefs,
      _FakeUserService(hasilLogin: const [], hasilProfil: const []),
    );

    final pulih = await container
        .read(loginControllerProvider.notifier)
        .restoreSession();

    expect(pulih, isFalse);
    expect(prefs.getString(AppConstant.keySavedSession), isNull);
    expect(prefs.getString(AppConstant.keyRememberMe), isNull);
    expect(prefs.getString(AppConstant.keyLoginSession), isNull);
  });
}
