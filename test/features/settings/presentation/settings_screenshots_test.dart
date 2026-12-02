// WI-039 session 4: comparison renders of `A-S60-Settings`,
// `B-S60-Settings` and `B-S61-Appearance` — the real views on the
// artboard's 390 × 844 phone with the artboards' sample values, the Low
// Tide accent, the bundled fonts, and the mode's dock (the app draws it
// over Settings; the artboards leave it out). Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-039/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/settings/domain/fixed_accent.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/shared/settings_parts.dart';
import 'package:offbeat_music/features/settings/presentation/simple/simple_settings_view.dart';
import 'package:offbeat_music/features/settings/presentation/studio/studio_appearance_view.dart';
import 'package:offbeat_music/features/settings/presentation/studio/studio_settings_view.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-039';

SettingsValues _values(AppMode mode) => SettingsValues(
  mode: mode,
  themeMode: ThemeMode.dark,
  crossfade: true,
  gapless: true,
  normaliseVolume: false,
  folders: '2 folders',
  scan: 'Today, 6:40 pm',
  sleepTimer: 'Off',
  storage: '4.2 GB',
);

SettingsActions _actions(AppMode mode) => SettingsActions(
  onBack: () {},
  onSwitchMode: (_) {},
  onTheme: (_) {},
  onCrossfade: (_) {},
  onGapless: (_) {},
  onNormaliseVolume: (_) {},
  onScan: () {},
  onLicences: () {},
  onMusicFolders: mode == AppMode.studio ? () {} : null,
  onAppearance: () {},
  onPlayback: () {},
  onEqualizer: () {},
  onSleepTimer: () {},
  onStorage: () {},
  onCarMode: () {},
);

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('A-S60-Settings', (tester) async {
    await captureArtboard(
      tester,
      'A-S60-Settings',
      AppMode.simple,
      SimpleSettingsView(
        values: _values(AppMode.simple),
        actions: _actions(AppMode.simple),
      ),
      directory: _directory,
      check: () {
        expect(find.text('Open-source licences'), findsOneWidget);
        expect(find.text('Today, 6:40 pm'), findsOneWidget);
      },
    );
  });

  testWidgets('B-S60-Settings', (tester) async {
    await captureArtboard(
      tester,
      'B-S60-Settings',
      AppMode.studio,
      StudioSettingsView(
        values: _values(AppMode.studio),
        actions: _actions(AppMode.studio),
      ),
      directory: _directory,
      check: () {
        expect(find.text('About Offbeat'), findsOneWidget);
        expect(find.text('Storage'), findsOneWidget);
      },
    );
  });

  testWidgets('B-S61-Appearance', (tester) async {
    await captureArtboard(
      tester,
      'B-S61-Appearance',
      AppMode.studio,
      StudioAppearanceView(
        values: const AppearanceValues(
          themeMode: ThemeMode.dark,
          accentSource: AccentSource.artwork,
          fixedAccent: FixedAccent.brass,
          trueBlack: false,
          reduceMotion: false,
          sleeveCorners: SleeveCorners.soft,
        ),
        actions: AppearanceActions(
          onBack: () {},
          onTheme: (_) {},
          onAccentSource: (_) {},
          onFixedAccent: (_) {},
          onTrueBlack: (_) {},
          onReduceMotion: (_) {},
          onSleeveCorners: (_) {},
        ),
      ),
      directory: _directory,
      check: () => expect(find.text('Sleeve corners'), findsOneWidget),
    );
  });
}
