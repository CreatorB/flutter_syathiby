import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muslim_core/muslim_core.dart';
import 'package:syathiby/presentation/ibadah/ibadah_screen.dart';

class _LokasiStub extends MuslimLocationProvider {
  const _LokasiStub();

  @override
  Future<MuslimCoordinates> current() async {
    return const MuslimCoordinates(latitude: -6.2, longitude: 106.8);
  }
}

class _KompasStub extends MuslimCompassProvider {
  const _KompasStub();

  @override
  Stream<double> headingStream() {
    return Stream<double>.value(0);
  }
}

void main() {
  Widget buildApp({
    required Set<MuslimMenu> menus,
    bool withProviders = true,
  }) {
    return MaterialApp(
      home: MuslimCoreScope(
        config: MuslimCoreConfig(
          enabledMenus: menus,
          locationProvider: withProviders ? const _LokasiStub() : null,
          compassProvider: withProviders ? const _KompasStub() : null,
        ),
        child: const IbadahScreen(),
      ),
    );
  }

  test('berkas setelan mengaktifkan seluruh menu paket', () async {
    final config = await MuslimCoreConfig.loadFromAsset(
      'assets/muslim_core.json',
    );

    expect(
      config.enabledMenus,
      containsAll(<MuslimMenu>[
        MuslimMenu.quran,
        MuslimMenu.hadith,
        MuslimMenu.prayerTime,
        MuslimMenu.qibla,
        MuslimMenu.dhikrMorning,
        MuslimMenu.dhikrEvening,
        MuslimMenu.murottal,
        MuslimMenu.radio,
        MuslimMenu.tv,
      ]),
    );
    expect(config.warnings, isEmpty);
  });

  testWidgets('layar Ibadah menampilkan tujuh menu inti', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      buildApp(
        menus: {
          MuslimMenu.quran,
          MuslimMenu.hadith,
          MuslimMenu.prayerTime,
          MuslimMenu.qibla,
          MuslimMenu.dhikrMorning,
          MuslimMenu.dhikrEvening,
          MuslimMenu.murottal,
        },
      ),
    );
    await tester.pump();

    expect(find.text('Al-Quran'), findsOneWidget);
    expect(find.text('Hadits'), findsOneWidget);
    expect(find.text('Jadwal Shalat'), findsOneWidget);
    expect(find.text('Arah Kiblat'), findsOneWidget);
    expect(find.text('Dzikir Pagi'), findsOneWidget);
    expect(find.text('Dzikir Petang'), findsOneWidget);
    expect(find.text('Murottal'), findsOneWidget);
  });

  testWidgets('menu paket tanpa provider tidak dirender', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      buildApp(
        menus: {
          MuslimMenu.quran,
          MuslimMenu.hadith,
          MuslimMenu.prayerTime,
          MuslimMenu.qibla,
          MuslimMenu.murottal,
        },
        withProviders: false,
      ),
    );
    await tester.pump();

    expect(find.text('Al-Quran'), findsOneWidget);
    expect(find.text('Hadits'), findsOneWidget);
    expect(find.text('Murottal'), findsOneWidget);
    expect(find.text('Jadwal Shalat'), findsNothing);
    expect(find.text('Arah Kiblat'), findsNothing);
  });
}
