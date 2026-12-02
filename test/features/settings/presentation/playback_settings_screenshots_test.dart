// WI-042 session 2, WI-043 session 3 (the Crossfade slider): comparison
// render of `B-S51-PlaybackSettings` — the real view on the artboard's
// 390 × 844 phone with the artboard's values (crossfade 6 s, gapless on,
// normalise on, Normal, both interruption switches on), the Low Tide
// accent, the bundled fonts and Studio's dock on the Studio tab. Written
// to docs/features/FEAT-002-flutter-app/screenshots/WI-043/ (WI-042's
// render, without the slider, stays in its own folder) with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/studio/studio_playback_settings_view.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-043';

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S51-PlaybackSettings', (tester) async {
    await captureArtboard(
      tester,
      'B-S51-PlaybackSettings',
      AppMode.studio,
      StudioPlaybackSettingsView(
        values: const PlaybackSettingsValues(
          crossfadeSeconds: 6,
          gapless: true,
          normaliseVolume: true,
          speed: 1,
          resumeAfterCall: true,
          pauseOnHeadphonesDisconnect: true,
        ),
        actions: PlaybackSettingsActions(
          onBack: () {},
          onCrossfade: (_) {},
          onGapless: (_) {},
          onNormaliseVolume: (_) {},
          onSpeed: (_) {},
          onResumeAfterCall: (_) {},
          onPauseOnHeadphonesDisconnect: (_) {},
        ),
      ),
      // Opened from the Studio tab, as on the artboard (Back → S-14).
      tab: ShellTab.studio,
      directory: _directory,
      check: () {
        expect(find.text('6 s'), findsOneWidget);
        expect(find.text('12 s'), findsOneWidget);
        expect(find.text('Pause when headphones disconnect'), findsOneWidget);
        expect(find.text('1.5×'), findsOneWidget);
      },
    );
  });
}
