import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:go_router/go_router.dart';
import 'package:muslim_core/muslim_core.dart';
import 'package:responsive_grid/responsive_grid.dart';
import 'package:syathiby/presentation/webview/chrome_safari_browser.dart';
import 'package:syathiby/presentation/widgets/elegant_3d_icon.dart';
import 'package:syathiby/res/strings.dart';
import 'package:syathiby/routing/app_router.dart';
import 'package:url_launcher/url_launcher.dart';

class IbadahScreen extends StatelessWidget {
  const IbadahScreen({super.key});

  static const String masjidTerdekatUrl =
      'https://www.google.com/maps/search/?api=1&query=masjid+terdekat';

  @override
  Widget build(BuildContext context) {
    final config = MuslimCoreScope.of(context);
    final entries = config.entries;
    final jumlahTile = entries.length + 2;
    if (jumlahTile == 0) {
      return const Scaffold(
        appBar: null,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Menu ibadah belum tersedia.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ibadah'),
      ),
      body: SingleChildScrollView(
        child: ResponsiveGridRow(
          children: [
            ...entries.map(
              (entry) => _tile(
                context,
                title: entry.title,
                icon: entry.icon,
                onTap: () => _bukaPaket(context, config, entry),
              ),
            ),
            _tile(
              context,
              title: 'Masjid Terdekat',
              icon: Icons.mosque,
              onTap: () => _bukaMasjidTerdekat(context),
            ),
            _tile(
              context,
              title: AppConstant.youtubeChannelName,
              icon: Icons.live_tv,
              onTap: () => context.goNamed(AppRoute.tv.name),
            ),
          ],
        ),
      ),
    );
  }

  ResponsiveGridCol _tile(
    BuildContext context, {
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return ResponsiveGridCol(
      lg: 2,
      md: 3,
      sm: 3,
      xs: 4,
      child: Column(
        children: [
          Elegant3DIconButton(
            iconData: icon,
            primaryColor: colorScheme.primary,
            size: 68,
            iconSize: 30,
            onTap: onTap,
          ),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _bukaPaket(
    BuildContext context,
    MuslimCoreConfig config,
    MuslimMenuEntry entry,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MuslimCoreNavigator(
          config: config,
          initialRoute: entry.routeId,
          initialExtra: entry.extra,
        ),
      ),
    );
  }

  Future<void> _bukaMasjidTerdekat(BuildContext context) async {
    if (kIsWeb) {
      await launchUrl(
        Uri.parse(masjidTerdekatUrl),
        mode: LaunchMode.externalApplication,
      );
      return;
    }
    final browser = MyChromeSafariBrowser();
    await browser.open(
      url: WebUri(masjidTerdekatUrl),
      settings: ChromeSafariBrowserSettings(
        shareState: CustomTabsShareState.SHARE_STATE_OFF,
        barCollapsingEnabled: true,
      ),
    );
  }
}
