// WI-048 (session 2): Listening stats' charts. The scale, shares and
// percentages; the day columns (heights, the time shown, picking by tap
// and drag, the table a screen reader gets, text × 2 and narrow screens);
// the ranked bars.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/history/presentation/studio/stats_charts.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../../../design/components/controls/harness.dart';

Duration min(int minutes) => Duration(minutes: minutes);

const Color tone = Color(0xFFC98D4B);

/// `B-S62`'s week: Mon 38, Tue 64, Wed 22, Thu 71, Fri 49, Sat 96, Sun 32.
const List<int> week = [38, 64, 22, 71, 49, 96, 32];
const List<String> days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const List<String> names = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

String text(int minutes) =>
    minutes >= 60 ? '${minutes ~/ 60} hr ${minutes % 60} min' : '$minutes min';

List<StatsColumn> columnsOf(List<int> minutes, {List<String>? labels}) => [
  for (var i = 0; i < minutes.length; i++)
    StatsColumn(
      value: min(minutes[i]),
      valueText: text(minutes[i]),
      label: labels?[i] ?? days[i % 7],
      selectedLabel: '${i + 1}',
      semanticLabel: names[i % 7],
    ),
];

/// A chart that keeps what is picked, as the screen will.
class PickingChart extends StatefulWidget {
  const PickingChart({super.key, required this.minutes, this.labels});

  final List<int> minutes;
  final List<String>? labels;

  @override
  State<PickingChart> createState() => PickingChartState();
}

class PickingChartState extends State<PickingChart> {
  int? picked;
  final picks = <int?>[];

  @override
  Widget build(BuildContext context) {
    final columns = columnsOf(widget.minutes, labels: widget.labels);
    final longest = columns.fold(
      Duration.zero,
      (max, c) => c.value > max ? c.value : max,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: StatsColumnChart(
        columns: columns,
        axis: StatsAxis.holding(longest),
        color: tone,
        semanticLabel: 'Listening per day this week.',
        picked: picked,
        onPick: (index) => setState(() {
          picks.add(index);
          picked = index;
        }),
      ),
    );
  }
}

Future<PickingChartState> pumpChart(
  WidgetTester tester, {
  List<int> minutes = week,
  List<String>? labels,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  await pumpControl(
    tester,
    Center(
      child: PickingChart(minutes: minutes, labels: labels),
    ),
    theme: OffbeatTheme.dark,
    size: size,
    textScale: textScale,
  );
  return tester.state<PickingChartState>(find.byType(PickingChart));
}

double heightOf(WidgetTester tester, int column) =>
    tester.getSize(find.byKey(ValueKey('stats-column-$column'))).height;

void main() {
  final l10n = AppLocalizationsEn();

  group('StatsAxis', () {
    test('the smallest step that holds the longest column', () {
      Duration top(Duration longest) => StatsAxis.holding(longest).top;
      expect(top(Duration.zero), min(10));
      expect(top(min(10)), min(10));
      expect(top(min(11)), min(20));
      expect(top(min(25)), min(30));
      expect(top(min(59)), min(60));
      expect(top(min(96)), const Duration(hours: 2)); // B-S62
      expect(top(const Duration(hours: 2)), const Duration(hours: 2));
      expect(
        top(const Duration(hours: 2, minutes: 1)),
        const Duration(hours: 4),
      );
      expect(top(const Duration(hours: 13)), const Duration(hours: 16));
      expect(top(const Duration(hours: 25)), const Duration(hours: 30));
      expect(top(const Duration(hours: 81)), const Duration(hours: 100));
      expect(top(const Duration(hours: 1500)), const Duration(hours: 1600));
    });

    test('labels: "2 h", "1 h", "30 min", "0"', () {
      final two = StatsAxis.holding(min(96));
      expect(StatsAxis.label(two.top, l10n), '2 h');
      expect(StatsAxis.label(two.half, l10n), '1 h');
      final hour = StatsAxis.holding(min(40));
      expect(StatsAxis.label(hour.top, l10n), '1 h');
      expect(StatsAxis.label(hour.half, l10n), '30 min');
      expect(StatsAxis.label(StatsAxis.holding(min(3)).half, l10n), '5 min');
      expect(StatsAxis.label(Duration.zero, l10n), '0');
    });

    test('heights: a share of the grid, whole pixels, at least 1', () {
      final axis = StatsAxis.holding(min(96));
      expect(axis.heightOf(min(120), 120), 120);
      expect(axis.heightOf(min(96), 120), 96);
      expect(axis.heightOf(min(38), 120), 38);
      expect(axis.heightOf(const Duration(seconds: 1), 120), 1);
      expect(axis.heightOf(Duration.zero, 120), 0);
    });
  });

  group('shares and percentages', () {
    test('ranked bars against the longest', () {
      expect(statsShares([min(125), min(78), min(51)]), [
        1.0,
        closeTo(0.624, 0.001),
        closeTo(0.408, 0.001),
      ]);
      expect(statsShares([Duration.zero, Duration.zero]), [0, 0]);
      expect(statsShares(const []), isEmpty);
    });

    test('whole percentages that add up to 100 (B-S62: 12, 23, 51, 14)', () {
      expect(statsPercentages([min(24), min(46), min(100), min(28)]), [
        12,
        23,
        51,
        14,
      ]);
      final thirds = statsPercentages([min(1), min(1), min(1)]);
      expect(thirds, [34, 33, 33]);
      expect(statsPercentages([min(5), Duration.zero]), [100, 0]);
      expect(statsPercentages([Duration.zero, Duration.zero]), [0, 0]);
    });
  });

  group('StatsColumnChart', () {
    testWidgets('columns in the data tone, as tall as their share of the '
        'axis; the grid reads 2 h, 1 h, 0; the longest shows its time', (
      tester,
    ) async {
      await pumpChart(tester);
      expect(heightOf(tester, 5), 96);
      expect(heightOf(tester, 0), 38);
      expect(heightOf(tester, 2), 22);
      final bar = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byKey(const ValueKey('stats-column-0')),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((bar.decoration as BoxDecoration).color, tone);
      expect(
        tester.getSize(find.byKey(const ValueKey('stats-column-0'))).width,
        20,
      );
      for (final label in ['2 h', '1 h', '0']) {
        expect(find.text(label), findsOneWidget);
      }
      // Only the longest day's time shows before anything is picked.
      expect(find.text('1 hr 36 min'), findsOneWidget);
      expect(find.text('38 min'), findsNothing);
      // Labels and numbers in text tokens, never the data tone.
      for (final t in tester.widgetList<Text>(find.byType(Text))) {
        expect(t.style?.color, isNot(tone));
      }
    });

    testWidgets('a tap picks the column under it, its time and bold label '
        'show; a second tap lets it go', (tester) async {
      final state = await pumpChart(tester);
      final monday = tester.getCenter(
        find.byKey(const ValueKey('stats-column-0')),
      );
      await tester.tapAt(monday);
      await tester.pump();
      expect(state.picked, 0);
      expect(find.text('38 min'), findsOneWidget);
      expect(find.text('1 hr 36 min'), findsNothing);
      final label = tester.widget<Text>(
        find.byKey(const ValueKey('stats-column-label-0')),
      );
      expect(label.data, '1'); // the picked label
      expect(label.style?.fontWeight, FontWeight.w700);

      // Over the column but above its bar still picks it.
      final wednesday = tester.getTopLeft(
        find.byKey(const ValueKey('stats-column-2')),
      );
      await tester.tapAt(wednesday.translate(10, -40));
      await tester.pump();
      expect(state.picked, 2);

      await tester.tapAt(wednesday.translate(10, -40));
      await tester.pump();
      expect(state.picked, isNull);
      expect(find.text('1 hr 36 min'), findsOneWidget);
    });

    testWidgets('a drag across the chart picks each column it passes', (
      tester,
    ) async {
      final state = await pumpChart(tester);
      final from = tester.getCenter(
        find.byKey(const ValueKey('stats-column-1')),
      );
      final to = tester.getCenter(find.byKey(const ValueKey('stats-column-4')));
      final gesture = await tester.startGesture(from);
      for (var step = 1; step <= 6; step++) {
        await gesture.moveTo(Offset.lerp(from, to, step / 6)!);
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      expect(state.picked, 4);
      expect(state.picks, containsAllInOrder([1, 2, 3, 4]));
    });

    testWidgets('a screen reader gets the chart, then a cell per column '
        '(a table): its name and time, selected when picked; no tap targets '
        'under 48', (tester) async {
      final semantics = tester.ensureSemantics();
      final state = await pumpChart(tester, size: const Size(360, 640));
      expect(
        find.bySemanticsLabel('Listening per day this week.'),
        findsOneWidget,
      );
      for (var i = 0; i < 7; i++) {
        expect(
          tester.getSemantics(find.byKey(ValueKey('stats-column-node-$i'))),
          matchesSemantics(
            label: '${names[i]}, ${text(week[i])}',
            hasSelectedState: true,
          ),
        );
      }
      // The grid's labels and the drawn time are not read twice.
      expect(find.bySemanticsLabel('2 h'), findsNothing);
      expect(find.bySemanticsLabel('1 hr 36 min'), findsNothing);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('stats-column-node-5'))),
      );
      await tester.pump();
      expect(state.picked, 5);
      expect(
        tester.getSemantics(find.byKey(const ValueKey('stats-column-node-5'))),
        matchesSemantics(
          label: 'Saturday, 1 hr 36 min',
          hasSelectedState: true,
          isSelected: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('"Mon" under each day where it fits, "M" where one does '
        'not (360 px, text × 2)', (tester) async {
      Future<String?> firstLabel(Size size, double scale) async {
        await pumpControl(
          tester,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: StatsColumnChart(
              columns: [
                for (var i = 0; i < 7; i++)
                  StatsColumn(
                    value: min(week[i]),
                    valueText: text(week[i]),
                    label: names[i].substring(0, 3),
                    narrowLabel: names[i][0],
                    semanticLabel: names[i],
                  ),
              ],
              axis: StatsAxis.holding(min(96)),
              color: tone,
              semanticLabel: 'Listening per day this week.',
              onPick: (_) {},
            ),
          ),
          theme: OffbeatTheme.dark,
          size: size,
          textScale: scale,
        );
        return tester
            .widget<Text>(find.byKey(const ValueKey('stats-column-label-0')))
            .data;
      }

      expect(await firstLabel(const Size(390, 844), 1), 'Mon');
      expect(await firstLabel(const Size(360, 640), 2), 'M');
      expect(tester.takeException(), isNull);
    });

    testWidgets('nothing played: no columns drawn, no time, grid 10 min', (
      tester,
    ) async {
      await pumpChart(tester, minutes: List.filled(7, 0));
      for (var i = 0; i < 7; i++) {
        expect(heightOf(tester, i), 0);
      }
      expect(find.text('10 min'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);
      expect(find.byKey(const ValueKey('stats-column-value')), findsNothing);
    });

    for (final size in screenSizes) {
      for (final scale in textScales) {
        testWidgets('a week and a 31-day month at ${size.width.toInt()} × '
            '${size.height.toInt()}, text × $scale: no overflow, the time '
            'stays inside the chart', (tester) async {
          await pumpChart(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          final chart = tester.getRect(find.byType(StatsColumnChart));
          final value = tester.getRect(
            find.byKey(const ValueKey('stats-column-value')),
          );
          expect(value.left, greaterThanOrEqualTo(chart.left));
          expect(value.right, lessThanOrEqualTo(chart.right + 0.5));

          // A month: 31 narrower columns, the first picked (its time is
          // kept inside the chart's left edge).
          final month = [for (var d = 0; d < 31; d++) (d * 37) % 130];
          final labels = [
            for (var d = 0; d < 31; d++) d % 7 == 0 ? '${d + 1}' : '',
          ];
          final state = await pumpChart(
            tester,
            minutes: month,
            labels: labels,
            size: size,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          final first = tester.getRect(
            find.byKey(const ValueKey('stats-column-1')),
          );
          expect(first.width, lessThan(StatsColumnChart.columnWidth));
          await tester.tapAt(first.center);
          await tester.pump();
          expect(state.picked, 1);
          final shown = tester.getRect(
            find.byKey(const ValueKey('stats-column-value')),
          );
          final box = tester.getRect(find.byType(StatsColumnChart));
          expect(shown.left, greaterThanOrEqualTo(box.left));
          expect(shown.right, lessThanOrEqualTo(box.right + 0.5));
        });
      }
    }
  });

  group('StatsRankedBar', () {
    Future<void> pumpBars(
      WidgetTester tester, {
      double textScale = 1,
      Size size = const Size(390, 844),
    }) => pumpControl(
      tester,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            for (final (name, share, value) in [
              ('Mira Solanke', 1.0, '2 hr 5 min'),
              ('Juno Varela', 0.62, '1 hr 18 min'),
              (
                'A very long artist name that does not fit on one line',
                0.41,
                '51 min',
              ),
            ])
              StatsRankedBar(
                label: name,
                valueText: value,
                share: share,
                color: tone,
                leading: const SizedBox.square(dimension: 36),
              ),
          ],
        ),
      ),
      theme: OffbeatTheme.dark,
      size: size,
      textScale: textScale,
    );

    testWidgets('name and time over a 6 px bar in the data tone, as wide as '
        'its share; one node to a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpBars(tester);
      final bars = find.byKey(const ValueKey('stats-ranked-bar'));
      expect(bars, findsNWidgets(3));
      final full = tester.getSize(bars.at(0));
      final second = tester.getSize(bars.at(1));
      expect(full.height, 6);
      expect(second.width, closeTo(full.width * 0.62, 0.5));
      final bar = tester.widget<Container>(bars.at(0));
      expect((bar.decoration! as BoxDecoration).color, tone);
      expect(
        tester.getSize(find.byType(StatsRankedBar).first).height,
        greaterThanOrEqualTo(44),
      );
      expect(find.bySemanticsLabel('Mira Solanke, 2 hr 5 min'), findsOneWidget);
      expect(find.bySemanticsLabel('2 hr 5 min'), findsNothing);
      semantics.dispose();
    });

    for (final size in screenSizes) {
      for (final scale in textScales) {
        testWidgets('at ${size.width.toInt()} × ${size.height.toInt()}, '
            'text × $scale: no overflow (long names end in an ellipsis)', (
          tester,
        ) async {
          await pumpBars(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
