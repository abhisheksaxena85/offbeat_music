// WI-048 session 3: comparison render of `B-S62-ListeningStats` — the real
// view on the artboard's 390 × 844 phone with the artboard's sample week
// (6 hr 12 min; Mon 38, Tue 64, Wed 22, Thu 71, Fri 49, Sat 96, Sun 32
// minutes, so the columns are 38, 64, 22, 71, 49, 96 and 32 px on the
// 2-hour axis), its top artists (2 hr 5 min, 1 hr 18 min, 51 min) and parts
// of the day (12, 23, 51, 14 %), the Low Tide accent (data tone #C98D4B),
// the bundled fonts and Studio's dock with the You tab selected. "Top
// songs" is not on the artboard (the WI asks for top tracks); fictional
// songs fill it. Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-048/ with
// --dart-define=WRITE_SCREENSHOTS=true.
// BUG-022: the same with the second top artist missing its tag (stored
// blank), named by `displayArtist` as the page does: "Unknown artist";
// written to docs/features/FEAT-002-flutter-app/screenshots/BUG-022/.
import 'package:flutter/widgets.dart' show Locale, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/history/domain/listening_stats.dart';
import 'package:offbeat_music/features/history/presentation/studio/listening_stats_view.dart';
import 'package:offbeat_music/features/history/presentation/studio/stats_charts.dart';
import 'package:offbeat_music/features/library/presentation/shared/display_names.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-048';
const String _bug022Directory =
    'docs/features/FEAT-002-flutter-app/screenshots/BUG-022';

const List<int> _week = [38, 64, 22, 71, 49, 96, 32];
const List<String> _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String _time(int minutes) => minutes >= 60
    ? minutes % 60 == 0
          ? '${minutes ~/ 60} hr'
          : '${minutes ~/ 60} hr ${minutes % 60} min'
    : '$minutes min';

void main() {
  setUpAll(loadScreenshotFonts);

  final blank = displayArtist('', lookupAppLocalizations(const Locale('en')));
  for (final (artboard, directory, secondArtist) in [
    ('B-S62-ListeningStats', _directory, 'Juno Varela'),
    ('B-S62-ListeningStats-blank-artist', _bug022Directory, blank),
  ]) {
    testWidgets(artboard, (tester) async {
      await _capture(tester, artboard, directory, secondArtist);
      if (secondArtist == blank) {
        expect(find.text('Unknown artist'), findsOneWidget);
      }
    });
  }
}

Future<void> _capture(
  WidgetTester tester,
  String artboard,
  String directory,
  String secondArtist,
) async {
  {
    await captureArtboard(
      tester,
      artboard,
      AppMode.studio,
      ListeningStatsView(
        values: ListeningStatsValues(
          period: StatsPeriod.week,
          heroLabel: 'This week',
          heroValue: '6 hr 12 min',
          changeLine: '48 min more than last week',
          chartLabel:
              'Listening per day this week. Saturday was the longest at '
              '1 hr 36 min.',
          columns: [
            for (var i = 0; i < 7; i++)
              StatsColumn(
                value: Duration(minutes: _week[i]),
                valueText: _time(_week[i]),
                label: _days[i].substring(0, 3),
                narrowLabel: _days[i][0],
                semanticLabel: _days[i],
              ),
          ],
          axis: StatsAxis.holding(const Duration(minutes: 96)),
          picked: null,
          topArtists: [
            const StatsRow(
              label: 'Mira Solanke',
              valueText: '2 hr 5 min',
              share: 1,
            ),
            StatsRow(
              label: secondArtist,
              valueText: '1 hr 18 min',
              share: 0.62,
            ),
            const StatsRow(
              label: 'Riya Fontaine',
              valueText: '51 min',
              share: 0.41,
            ),
          ],
          topSongs: const [
            StatsRow(label: 'Low Tide Radio', valueText: '9 plays', share: 1),
            StatsRow(
              label: 'Paper Lanterns',
              valueText: '6 plays',
              share: 0.67,
            ),
            StatsRow(label: 'Second Summer', valueText: '4 plays', share: 0.44),
          ],
          songsPlayed: '38 songs played',
          dayParts: const [
            StatsRow(label: 'Morning', valueText: '12%', share: 0.24),
            StatsRow(label: 'Afternoon', valueText: '23%', share: 0.46),
            StatsRow(label: 'Evening', valueText: '51%', share: 1),
            StatsRow(label: 'Night', valueText: '14%', share: 0.28),
          ],
          played: true,
        ),
        actions: ListeningStatsActions(
          onBack: () {},
          onPeriod: (_) {},
          onPick: (_) {},
          onRetry: () {},
        ),
      ),
      directory: directory,
      tab: ShellTab.you,
      check: () {
        expect(find.text('6 hr 12 min'), findsOneWidget);
        expect(find.text('1 hr 36 min'), findsOneWidget);
        for (final (column, height) in const [
          (0, 38.0),
          (1, 64.0),
          (2, 22.0),
          (3, 71.0),
          (4, 49.0),
          (5, 96.0),
          (6, 32.0),
        ]) {
          expect(
            tester.getSize(find.byKey(ValueKey('stats-column-$column'))).height,
            height,
          );
        }
      },
    );
  }
}
