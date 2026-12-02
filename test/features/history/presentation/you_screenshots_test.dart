// WI-040 session 2: comparison render of `B-S15-You` — the real view on the
// artboard's 390 × 844 phone with the artboard's sample week (6 hr 12 min;
// minutes per day chosen so the bars are the artboard's 22, 37, 13, 41, 29,
// 56 and 19 px), the Low Tide accent (its data tone #C98D4B), the bundled
// fonts and Studio's dock with the You tab selected. Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-040/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/history/presentation/studio/you_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-040';

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S15-You', (tester) async {
    await captureArtboard(
      tester,
      'B-S15-You',
      AppMode.studio,
      YouView(
        values: YouValues(
          listened: '6 hr 12 min',
          days: [
            for (final minutes in [38, 63, 22, 70, 50, 96, 33])
              Duration(minutes: minutes),
          ],
          dayLetters: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
          chartLabel:
              'Listening per day this week. Saturday was the longest at '
              '1 hr 36 min.',
          theme: 'Dark',
        ),
        actions: YouActions(
          onListeningStats: () {},
          onHistory: () {},
          onAppearance: () {},
          onSettings: () {},
        ),
      ),
      directory: _directory,
      tab: ShellTab.you,
      check: () {
        expect(find.text('6 hr 12 min'), findsOneWidget);
        expect(find.text('Sign in'), findsNothing);
        for (final (day, height) in const [
          (0, 22.0),
          (1, 37.0),
          (2, 13.0),
          (3, 41.0),
          (4, 29.0),
          (5, 56.0),
          (6, 19.0),
        ]) {
          expect(
            tester.getSize(find.byKey(ValueKey('you-day-bar-$day'))).height,
            height,
          );
        }
      },
    );
  });
}
