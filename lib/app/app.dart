import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/icons/icon_licences.dart';
import '../design/theme/font_licences.dart';
import '../design/theme/offbeat_theme.dart';
import '../design/theme/theme_mode.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

/// Root widget: wires the router, the Lamplight themes and localisation into
/// [MaterialApp.router].
class OffbeatApp extends ConsumerWidget {
  const OffbeatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Idempotent: register the bundled font's and the icons' licences on the
    // first build.
    registerFontLicences();
    registerIconLicences();
    return MaterialApp.router(
      routerConfig: ref.watch(routerProvider),
      theme: OffbeatTheme.light,
      darkTheme: OffbeatTheme.dark,
      themeMode: ref.watch(themeModeControllerProvider),
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
