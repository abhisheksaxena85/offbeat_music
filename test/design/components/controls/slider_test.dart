// WI-043: the settings slider row (`gen/s_studio.js` `slider`, S-51's
// Crossfade): the design's 106 px row with a 48 px target, whole steps,
// one change per gesture, arrow keys and screen-reader steps, disabled,
// text scale 2.0.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';

import 'harness.dart';

void main() {
  Future<List<int>> pump(
    WidgetTester tester, {
    int value = 6,
    bool enabled = true,
    double textScale = 1,
  }) async {
    final changes = <int>[];
    await pumpControl(
      tester,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            OffbeatSliderRow(
              label: 'Crossfade',
              value: value,
              min: 0,
              max: 12,
              valueText: (v) => v == 0 ? 'Off' : '$v s',
              semanticValueText: (v) => v == 0 ? 'Off' : '$v seconds',
              minLabel: 'Off',
              maxLabel: '12 s',
              onChanged: enabled ? changes.add : null,
            ),
          ],
        ),
      ),
      theme: OffbeatTheme.dark,
      textScale: textScale,
    );
    return changes;
  }

  Finder track() => find
      .descendant(
        of: find.byType(OffbeatSliderRow),
        matching: find.byType(CustomPaint),
      )
      .last;

  testWidgets('the design row: 106 tall, 48 px target on the track centre, '
      'the copy', (tester) async {
    await pump(tester);
    final row = tester.getRect(find.byType(OffbeatSliderRow));
    expect(row.height, 106);
    final target = tester.getRect(track());
    expect(target.height, 48);
    // Design: 12 padding + 22 label + 4 gap + 22 (half the 44 slider).
    expect(target.center.dy - row.top, 60);
    expect(target.width, 350 - 32);
    for (final text in ['Crossfade', '6 s', 'Off', '12 s']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // The end labels sit 66 into the row's content, as on the artboard.
    expect(tester.getTopLeft(find.text('Off')).dy - row.top, 12 + 66);
    // At the two ends of the track.
    expect(tester.getTopLeft(find.text('Off')).dx, target.left);
    expect(tester.getTopRight(find.text('12 s')).dx, target.right);
    expect(tester.getTopRight(find.text('6 s')).dx, target.right);
  });

  testWidgets('a tap sets the nearest whole step, once', (tester) async {
    final changes = await pump(tester);
    final r = tester.getRect(track());
    await tester.tapAt(Offset(r.left + r.width * 0.26, r.center.dy));
    await tester.pump();
    expect(changes, [3]);
  });

  testWidgets('a drag shows the value under the finger and reports once at '
      'its end', (tester) async {
    final changes = await pump(tester);
    final r = tester.getRect(track());
    final gesture = await tester.startGesture(
      r.centerLeft + const Offset(1, 0),
    );
    await gesture.moveTo(Offset(r.left + r.width * 0.9, r.center.dy));
    await tester.pump();
    expect(find.text('11 s'), findsOneWidget);
    expect(changes, isEmpty);
    await gesture.moveTo(Offset(r.right + 40, r.center.dy));
    await tester.pump();
    expect(find.text('12 s'), findsNWidgets(2), reason: 'value and end');
    await gesture.up();
    await tester.pump();
    expect(changes, [12]);
  });

  testWidgets('arrow keys and screen-reader steps move one step', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final changes = await pump(tester);
    expect(
      tester.getSemantics(find.byType(OffbeatSliderRow)),
      isSemantics(
        label: 'Crossfade',
        value: '6 seconds',
        increasedValue: '7 seconds',
        decreasedValue: '5 seconds',
        isSlider: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    final node = tester.getSemantics(find.byType(OffbeatSliderRow));
    node.owner!
      ..performAction(node.id, SemanticsAction.increase)
      ..performAction(node.id, SemanticsAction.decrease);
    expect(changes, [7, 5]);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(changes, [7, 5, 7, 5]);
    semantics.dispose();
  });

  testWidgets('at an end there is no step past it', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, value: 0);
    expect(
      tester.getSemantics(find.byType(OffbeatSliderRow)),
      isSemantics(
        label: 'Crossfade',
        value: 'Off',
        increasedValue: '1 seconds',
        isSlider: true,
        hasIncreaseAction: true,
        hasDecreaseAction: false,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('disabled: taps do nothing', (tester) async {
    await pump(tester, enabled: false);
    final r = tester.getRect(track());
    await tester.tapAt(r.center);
    await tester.pump();
    expect(find.text('6 s'), findsOneWidget);
  });

  testWidgets('text scale 2.0 lays out without overflow', (tester) async {
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Crossfade'), findsOneWidget);
  });
}
