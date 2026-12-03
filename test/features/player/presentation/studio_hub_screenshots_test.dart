// WI-040 session 1: comparison render of `B-S14-Studio` — the real view on
// the artboard's 390 × 844 phone with the artboard's sample values (Warm
// for Studio Buds, 6 seconds, Off, Normal), the Low Tide accent, the
// bundled fonts and Studio's dock with the Studio tab selected. Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-040/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_hub_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-040';

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S14-Studio', (tester) async {
    final warm = EqPreset.builtIns.firstWhere((preset) => preset.id == 'warm');
    await captureArtboard(
      tester,
      'B-S14-Studio',
      AppMode.studio,
      StudioHubView(
        values: StudioHubValues(
          eqGainsDb: warm.gainsDb,
          equalizer: 'Warm, for Studio Buds',
          crossfade: '6 seconds',
          sleepTimer: 'Off',
          speed: 'Normal',
          output: 'Studio Buds',
        ),
        actions: StudioHubActions(
          onEqualizer: () {},
          onCrossfade: () {},
          onSleepTimer: () {},
          onOutput: () {},
          onSpeed: () {},
          onCarMode: () {},
          onVisualizer: () {},
        ),
      ),
      directory: _directory,
      tab: ShellTab.studio,
      check: () {
        expect(find.text('Warm, for Studio Buds'), findsOneWidget);
        expect(find.text('Big buttons for the road'), findsOneWidget);
        // WI-060: the Visualizer tile is shown (hidden before, ADR-008).
        expect(find.text('Full-screen ambience'), findsOneWidget);
      },
    );
  });
}
