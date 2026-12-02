import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/icons/icon_licences.dart';
import '../design/theme/font_licences.dart';
import '../design/theme/offbeat_theme.dart';
import '../features/settings/data/settings_providers.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'startup/app_startup.dart';

/// Root widget: wires the router, the Lamplight themes and localisation into
/// [MaterialApp.router], and starts the app ([appServicesProvider]; S-01
/// Launch shows meanwhile).
///
/// The theme is the stored one (`themeModeSettingProvider`, WI-021) once the
/// settings store is loaded, dark before that (as the native splash). The
/// Appearance settings apply live too (WI-039): "True black background"
/// (the dark theme's `bg`), "Sleeve corners" (`OffbeatSleeveShape`) and
/// "Reduce motion" (the app's `MediaQuery.disableAnimations`, on with the
/// phone's own setting as well, so every motion rule follows it).
class OffbeatApp extends ConsumerWidget {
  const OffbeatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Idempotent: register the bundled font's and the icons' licences on the
    // first build.
    registerFontLicences();
    registerIconLicences();
    final started = ref.watch(
      appServicesProvider.select((services) => services.hasValue),
    );
    final sleeveScale = started
        ? ref.watch(sleeveCornersSettingProvider).scale
        : 1.0;
    final trueBlack = started && ref.watch(trueBlackSettingProvider);
    final reduceMotion = started && ref.watch(reduceMotionSettingProvider);
    return MaterialApp.router(
      routerConfig: ref.watch(routerProvider),
      theme: OffbeatTheme.lightWith(sleeveScale: sleeveScale),
      darkTheme: OffbeatTheme.darkWith(
        trueBlack: trueBlack,
        sleeveScale: sleeveScale,
      ),
      themeMode: started ? ref.watch(themeModeSettingProvider) : ThemeMode.dark,
      // Always there, so turning the setting on or off does not rebuild the
      // navigator below.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            disableAnimations: media.disableAnimations || reduceMotion,
          ),
          child: child!,
        );
      },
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
