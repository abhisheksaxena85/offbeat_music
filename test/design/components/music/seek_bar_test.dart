// WI-018 AC2: the seek bar reports drag start, update and end and shows the
// time label while dragging. Also: look (`kit.js` `K.seek`), thickening
// under the finger, tap to seek, semantics, keyboard, 48 px target.
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../controls/harness.dart';
import 'support.dart';

const _len = Duration(minutes: 3, seconds: 42);
const _at = Duration(minutes: 1, seconds: 24);

/// Width of the bar: 390 less the 20 px margins.
const double _w = 350;

class _Log {
  final events = <String>[];

  void start(Duration d) => events.add('start ${formatTrackTime(d)}');
  void change(Duration d) => events.add('change ${formatTrackTime(d)}');
  void end(Duration d) => events.add('end ${formatTrackTime(d)}');
}

Future<void> _pump(
  WidgetTester tester,
  _Log log, {
  bool dark = true,
  bool reduceMotion = false,
  Duration position = _at,
}) => pumpControl(
  tester,
  Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      children: [
        const SizedBox(height: 100),
        OffbeatSeekBar(
          position: position,
          duration: _len,
          onChangeStart: log.start,
          onChanged: log.change,
          onChangeEnd: log.end,
        ),
      ],
    ),
  ),
  theme: accentTheme(dark: dark),
  disableAnimations: reduceMotion,
);

Iterable<CustomPaint> _paints(WidgetTester tester) => tester.widgetList(
  find.descendant(
    of: find.byType(OffbeatSeekBar),
    matching: find.byType(CustomPaint),
  ),
);

/// The point on the track at [fraction] of its length.
Offset _onTrack(WidgetTester tester, double fraction) {
  final topLeft = tester.getTopLeft(find.byType(OffbeatSeekBar));
  return topLeft +
      Offset(
        _w * fraction,
        OffbeatSeekBar.hitOverhang + OffbeatSeekBar.band / 2,
      );
}

void main() {
  for (final dark in [true, false]) {
    testWidgets('6 px track in surface-3, played part in the accent, '
        'text-1 thumb, times in micro (${dark ? 'dark' : 'light'})', (
      tester,
    ) async {
      await _pump(tester, _Log(), dark: dark);
      final c = dark ? OffbeatColors.dark : OffbeatColors.light;
      final paints = _paints(tester);
      expect(painterField<double>(paints, 'fraction'), closeTo(84 / 222, 1e-9));
      expect(painterField<double>(paints, 'active'), 0);
      expect(painterField<Color>(paints, 'track'), c.surface3);
      expect(
        painterField<Color>(paints, 'played'),
        dark ? lowTide.accentDark : lowTide.accentLight,
      );
      expect(painterField<Color>(paints, 'thumb'), c.text1);
      for (final time in ['1:24', '3:42']) {
        final style = tester.widget<Text>(find.text(time)).style!;
        expect(style.fontSize, 11);
        expect(style.color, c.text2);
        expect(
          style.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      }
      expect(find.byKey(OffbeatSeekBar.dragLabelKey), findsNothing);
    });
  }

  testWidgets('a target of at least 48 px; the times sit 8 under the bar', (
    tester,
  ) async {
    await _pump(tester, _Log());
    final bar = find.byType(OffbeatSeekBar);
    expect(tester.getSize(bar).width, _w);
    expect(tester.getSize(bar).height, greaterThanOrEqualTo(48));
    // Track centre 14 + 10 from the top; times 8 under the 20 px band.
    final top = tester.getTopLeft(bar).dy;
    expect(
      tester.getTopLeft(find.text('1:24')).dy - top,
      OffbeatSeekBar.hitOverhang + OffbeatSeekBar.band + 8,
    );
    // The top edge of the target still seeks.
    final log = _Log();
    await _pump(tester, log);
    await tester.tapAt(tester.getTopLeft(bar) + const Offset(_w / 2, 1));
    expect(log.events, ['start 1:51', 'change 1:51', 'end 1:51']);
  });

  testWidgets('AC2: a drag reports start, updates and end, and shows the '
      'time above the thumb while dragging', (tester) async {
    final log = _Log();
    await _pump(tester, log);
    final g = await tester.startGesture(_onTrack(tester, 0.5));
    await tester.pump();
    await g.moveBy(const Offset(40, 0));
    await tester.pump();
    // Start at the touch point (1:51), then the drag position.
    expect(log.events.first, 'start 1:51');
    expect(log.events, contains('change 1:51'));
    final label = find.byKey(OffbeatSeekBar.dragLabelKey);
    expect(label, findsOneWidget);
    await g.moveTo(_onTrack(tester, 0.75));
    await tester.pump();
    expect(log.events.last, 'change 2:46');
    expect(
      find.descendant(of: label, matching: find.text('2:46')),
      findsOneWidget,
    );
    // The time under the bar follows the thumb too.
    expect(find.text('2:46'), findsNWidgets(2));
    // The label is above the thumb and centred on it.
    expect(
      tester.getBottomLeft(label).dy,
      lessThan(_onTrack(tester, 0.75).dy - OffbeatSeekBar.activeThumbSize / 2),
    );
    expect(tester.getCenter(label).dx, closeTo(_onTrack(tester, 0.75).dx, 1));
    await g.up();
    await tester.pump();
    expect(log.events.last, 'end 2:46');
    expect(log.events.where((e) => e.startsWith('start')), hasLength(1));
    expect(log.events.where((e) => e.startsWith('end')), hasLength(1));
    expect(label, findsNothing);
  });

  testWidgets('drag past the ends clamps to 0:00 and the length', (
    tester,
  ) async {
    final log = _Log();
    await _pump(tester, log);
    final g = await tester.startGesture(_onTrack(tester, 0.5));
    await g.moveBy(const Offset(-400, 0));
    await tester.pump();
    expect(log.events.last, 'change 0:00');
    await g.moveBy(const Offset(900, 0));
    await tester.pump();
    expect(log.events.last, 'change 3:42');
    await g.up();
    expect(log.events.last, 'end 3:42');
  });

  testWidgets('a tap reports start, change and end at the tapped point', (
    tester,
  ) async {
    final log = _Log();
    await _pump(tester, log);
    await tester.tapAt(_onTrack(tester, 0.25));
    expect(log.events, ['start 0:55', 'change 0:55', 'end 0:55']);
  });

  testWidgets('thickens under the finger over 120 ms; at once with reduce '
      'motion', (tester) async {
    await _pump(tester, _Log());
    final g = await tester.startGesture(_onTrack(tester, 0.5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final halfway = painterField<double>(_paints(tester), 'active');
    expect(halfway, greaterThan(0));
    expect(halfway, lessThan(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painterField<double>(_paints(tester), 'active'), 1);
    await g.up();
    await tester.pumpAndSettle();
    expect(painterField<double>(_paints(tester), 'active'), 0);

    await _pump(tester, _Log(), reduceMotion: true);
    final g2 = await tester.startGesture(_onTrack(tester, 0.5));
    await tester.pump();
    expect(painterField<double>(_paints(tester), 'active'), 1);
    await g2.up();
    await tester.pump();
    expect(painterField<double>(_paints(tester), 'active'), 0);
  });

  testWidgets('read as a slider; swipes move it by 10 s', (tester) async {
    final handle = tester.ensureSemantics();
    final log = _Log();
    await _pump(tester, log);
    final node = tester.getSemantics(find.byType(OffbeatSeekBar));
    expect(
      node,
      isSemantics(
        isSlider: true,
        label: 'Position in track',
        value: '1:24 of 3:42',
        increasedValue: '1:34 of 3:42',
        decreasedValue: '1:14 of 3:42',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    tester.semantics.increase(find.semantics.byLabel('Position in track'));
    expect(log.events, ['start 1:34', 'change 1:34', 'end 1:34']);
    log.events.clear();
    tester.semantics.decrease(find.semantics.byLabel('Position in track'));
    expect(log.events.last, 'end 1:14');
    handle.dispose();
  });

  testWidgets('left / right arrow keys move it by 10 s', (tester) async {
    final log = _Log();
    final node = FocusNode();
    addTearDown(node.dispose);
    await pumpControl(
      tester,
      Center(
        child: SizedBox(
          width: _w,
          child: OffbeatSeekBar(
            position: _at,
            duration: _len,
            focusNode: node,
            onChangeEnd: log.end,
          ),
        ),
      ),
      theme: OffbeatTheme.dark,
    );
    node.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(log.events, ['end 1:34']);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(log.events.last, 'end 1:14');
  });

  testWidgets('no callbacks: does not react and reads as disabled', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpControl(
      tester,
      const Center(
        child: SizedBox(
          width: _w,
          child: OffbeatSeekBar(position: _at, duration: _len),
        ),
      ),
      theme: OffbeatTheme.dark,
    );
    final g = await tester.startGesture(
      tester.getCenter(find.byType(OffbeatSeekBar)),
    );
    await g.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(find.byKey(OffbeatSeekBar.dragLabelKey), findsNothing);
    await g.up();
    final data = tester
        .getSemantics(find.byType(OffbeatSeekBar))
        .getSemanticsData();
    expect(data.flagsCollection.isEnabled, isNot(Tristate.isTrue));
    handle.dispose();
  });

  testWidgets('a zero-length track shows 0:00 and does not divide by zero', (
    tester,
  ) async {
    await pumpControl(
      tester,
      Center(
        child: SizedBox(
          width: _w,
          child: OffbeatSeekBar(
            position: Duration.zero,
            duration: Duration.zero,
            onChangeEnd: (_) {},
          ),
        ),
      ),
      theme: OffbeatTheme.dark,
    );
    expect(find.text('0:00'), findsNWidgets(2));
    expect(painterField<double>(_paints(tester), 'fraction'), 0);
  });
}
