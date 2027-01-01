import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:muslim_core/muslim_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syathiby/presentation/ibadah/ibadah_screen.dart';

const MuslimCoreConfig _config = MuslimCoreConfig(
  enabledMenus: <MuslimMenu>{MuslimMenu.radio},
  radioStations: <RadioStation>[
    RadioStation(
      city: 'Jakarta',
      frequency: '107.7',
      type: RadioType.fm,
      streamUrl: 'https://example.test/stream.mp3',
    ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{});

  testWidgets('tombol kembali di layar radio kembali ke halaman ibadah',
      (tester) async {
    final GoRouter router = GoRouter(
      initialLocation: '/prayer',
      navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'root'),
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => navigationShell,
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'branch'),
              routes: <RouteBase>[
                GoRoute(
                  path: '/prayer',
                  builder: (context, state) => const IbadahScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MuslimCoreScope(
        config: _config,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.radio_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Frekuensi'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Frekuensi'), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    expect(find.text('Ibadah'), findsOneWidget);
  });
}
