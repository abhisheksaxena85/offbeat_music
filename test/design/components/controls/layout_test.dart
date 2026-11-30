// WI-017 verification: every control lays out without overflow at text
// scale 1.0 and 2.0, at 360 × 640 and 430 × 932, in both themes; every
// tappable control has a 48 × 48 target (AC2, 48 since the owner's decision
// of 2026-11-30, WI-018); and the accent fill appears
// only on selected chips (AC5).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/animated_accent.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import 'buttons_test.dart' show lowTide;
import 'harness.dart';
import 'sheet.dart';

void main() {
  final themes = {'dark': OffbeatTheme.dark, 'light': OffbeatTheme.light};

  for (final MapEntry(key: themeName, value: theme) in themes.entries) {
    for (final size in screenSizes) {
      for (final scale in textScales) {
        final name =
            '$themeName ${size.width.toInt()}×${size.height.toInt()} '
            'text ×$scale';
        testWidgets('no overflow: $name', (tester) async {
          await pumpControl(
            tester,
            const SingleChildScrollView(child: AllControls()),
            theme: theme,
            size: size,
            textScale: scale,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // All the copy is there, none of it cut to nothing.
          for (final copy in [
            'Play',
            'Shuffle',
            'Playlists',
            'Mode',
            'Simple',
            'Studio',
            'System',
            'Crossfade between songs',
            'Keeps every song at a similar loudness',
            'Today, 6:40 pm',
            'Daily mixes',
            'See all',
            'Create',
          ]) {
            final text = find.text(copy);
            expect(text, findsWidgets, reason: copy);
            expect(tester.getSize(text.first).width, greaterThan(0));
          }
        });
      }
    }
  }

  testWidgets('AC2: every tappable control has a 48 × 48 target', (
    tester,
  ) async {
    await pumpControl(
      tester,
      const SingleChildScrollView(child: AllControls()),
      theme: OffbeatTheme.dark,
      size: const Size(360, 640),
    );
    final hits = find.byType(OffbeatPressable);
    expect(hits, findsAtLeastNWidgets(30));
    for (final element in hits.evaluate()) {
      final size = (element.renderObject! as RenderBox).size;
      expect(size.width, greaterThanOrEqualTo(48), reason: '$element');
      expect(size.height, greaterThanOrEqualTo(48), reason: '$element');
    }
  });

  testWidgets('AC2: every tappable control has a label or a role', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpControl(
      tester,
      const SingleChildScrollView(child: AllControls()),
      theme: OffbeatTheme.dark,
      size: const Size(430, 932),
    );
    for (final element in find.byType(OffbeatPressable).evaluate()) {
      final data = tester
          .getSemantics(find.byWidget(element.widget))
          .getSemanticsData();
      expect(data.label, isNotEmpty, reason: '$element');
      expect(
        data.flagsCollection.isButton || data.flagsCollection.isLink,
        isTrue,
        reason: '$element',
      );
    }
    handle.dispose();
  });

  for (final MapEntry(key: themeName, value: base) in themes.entries) {
    testWidgets('AC5 $themeName: the accent fill is on selected chips only', (
      tester,
    ) async {
      // A non-brass accent, so the accent fill differs from every other
      // token in both themes.
      Future<List<Color>> fills({required bool selectedChip}) async {
        await pumpControl(
          tester,
          Builder(
            builder: (context) => Theme(
              data: themeWithAccent(Theme.of(context), lowTide),
              child: SingleChildScrollView(
                child: AllControls(selectedChip: selectedChip),
              ),
            ),
          ),
          theme: base,
          size: const Size(430, 2400),
        );
        await tester.pumpAndSettle();
        // The painted boxes (an AnimatedContainer paints through the
        // DecoratedBox it builds, so it is not counted twice).
        return [
          for (final w in tester.widgetList<Widget>(
            find.byWidgetPredicate((w) => w is DecoratedBox || w is ColoredBox),
          ))
            ?switch (w) {
              DecoratedBox(:final decoration) => decorationColor(decoration),
              ColoredBox(:final color) => color,
              _ => null,
            },
        ];
      }

      final accentFill = lowTide.accentDark;
      final without = await fills(selectedChip: false);
      final withChip = await fills(selectedChip: true);
      if (themeName == 'light') {
        // Nothing else uses it: the primary pill and the switch are Ink.
        expect(without, isNot(contains(accentFill)));
        expect(without, contains(OffbeatColors.light.text1));
      } else {
        // Dark: the primary pill and an "on" switch are the accent too
        // (the dark primary fill), so only the count changes.
        expect(without, contains(accentFill));
      }
      expect(
        withChip.where((c) => c == accentFill).length,
        without.where((c) => c == accentFill).length + 1,
      );
    });
  }
}
