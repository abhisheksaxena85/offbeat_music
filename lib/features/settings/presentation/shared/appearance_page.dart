import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/settings_providers.dart';
import '../studio/studio_appearance_view.dart';
import 'settings_page.dart' show storeSetting;

/// Appearance (S-61, Studio; WI-039): reads the six Appearance settings
/// and stores each change at once. The app follows live: `OffbeatApp`
/// builds its themes from the theme, true black, sleeve corners and reduce
/// motion; `accentPaletteProvider` follows the accent source and colour.
/// Simple has no Appearance screen (its theme control is on Settings; the
/// route sends it there, WI-027).
class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = AppearanceValues(
      themeMode: ref.watch(themeModeSettingProvider),
      accentSource: ref.watch(accentSourceSettingProvider),
      fixedAccent: ref.watch(fixedAccentSettingProvider),
      trueBlack: ref.watch(trueBlackSettingProvider),
      reduceMotion: ref.watch(reduceMotionSettingProvider),
      sleeveCorners: ref.watch(sleeveCornersSettingProvider),
    );
    final actions = AppearanceActions(
      onBack: () => context.pop(),
      onTheme: (v) => storeSetting(
        () => ref.read(themeModeSettingProvider.notifier).set(v),
      ),
      onAccentSource: (v) => storeSetting(
        () => ref.read(accentSourceSettingProvider.notifier).set(v),
      ),
      onFixedAccent: (v) => storeSetting(
        () => ref.read(fixedAccentSettingProvider.notifier).set(v),
      ),
      onTrueBlack: (v) => storeSetting(
        () => ref.read(trueBlackSettingProvider.notifier).set(v),
      ),
      onReduceMotion: (v) => storeSetting(
        () => ref.read(reduceMotionSettingProvider.notifier).set(v),
      ),
      onSleeveCorners: (v) => storeSetting(
        () => ref.read(sleeveCornersSettingProvider.notifier).set(v),
      ),
    );
    return StudioAppearanceView(values: values, actions: actions);
  }
}
