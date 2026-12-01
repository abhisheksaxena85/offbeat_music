// WI-018 AC3: the disc animation stops when paused and is absent with
// `MediaQuery.disableAnimations`. Also the ring, semantics and target of the
// disc (`kit.js` `K.disc`) and the equalizer bars (`K.eqBars`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/tokens/colors.dart';

import '../controls/harness.dart';
import 'support.dart';

Widget _disc({
  bool playing = true,
  double progress = 0.38,
  VoidCallback? onTap,
}) => Center(
  child: OffbeatDisc(
    artwork: const TestImage(Color(0xFF0F4C5C)),
    progress: progress,
    playing: playing,
    title: 'Salt in the Wiring',
    artist: 'Mira Solanke',
    onTap: onTap ?? () {},
  ),
);

double _turns(WidgetTester tester) => tester
    .widget<RotationTransition>(
      find.descendant(
        of: find.byType(OffbeatDisc),
        matching: find.byType(RotationTransition),
      ),
    )
    .turns
    .value;

/// One theme for the whole file: a new `ThemeData` per pump would start
/// MaterialApp's theme cross-fade, a running animation of its own.
final _theme = accentTheme();

void main() {
  group('OffbeatDisc', () {
    testWidgets('48 px: a 40 px circle sleeve in a 4 px ring, accent for the '
        'part played and surface-3 for the rest, a surface-2 hole', (
      tester,
    ) async {
      await pumpControl(tester, _disc(), theme: _theme);
      const c = OffbeatColors.dark;
      expect(tester.getSize(find.byType(CustomPaint).last), const Size(48, 48));
      final artwork = find.byType(OffbeatArtwork);
      expect(tester.getSize(artwork), const Size(40, 40));
      expect(
        tester.widget<OffbeatArtwork>(artwork).shape,
        OffbeatArtworkShape.circle,
      );
      final paints = tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(OffbeatDisc),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(painterField<double>(paints, 'progress'), 0.38);
      expect(painterField<Color>(paints, 'played'), lowTide.accentDark);
      expect(painterField<Color>(paints, 'rest'), c.surface3);
      final hole = tester
          .widgetList<Container>(find.byType(Container))
          .where((w) => w.constraints?.maxWidth == OffbeatDisc.holeSize);
      expect(hole, hasLength(1));
      expect((hole.single.decoration! as ShapeDecoration).color, c.surface2);
    });

    testWidgets('AC3: turns while playing, once every 9 s', (tester) async {
      await pumpControl(tester, _disc(), theme: _theme);
      expect(tester.hasRunningAnimations, isTrue);
      final before = _turns(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(_turns(tester) - before, closeTo(1 / 3, 0.01));
    });

    testWidgets('AC3: stops where it is when paused, and carries on when '
        'playing again', (tester) async {
      await pumpControl(tester, _disc(), theme: _theme);
      await tester.pump(const Duration(seconds: 2));
      final at = _turns(tester);
      expect(at, greaterThan(0));

      await pumpControl(tester, _disc(playing: false), theme: _theme);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(const Duration(seconds: 5));
      expect(_turns(tester), closeTo(at, 1e-9));

      await pumpControl(tester, _disc(), theme: _theme);
      await tester.pump(const Duration(seconds: 1));
      expect(_turns(tester), greaterThan(at));
    });

    testWidgets('AC3: no rotation at all with reduce motion', (tester) async {
      await pumpControl(
        tester,
        _disc(),
        theme: _theme,
        disableAnimations: true,
      );
      expect(
        find.descendant(
          of: find.byType(OffbeatDisc),
          matching: find.byType(RotationTransition),
        ),
        findsNothing,
      );
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('opens the player; named after the track; 48 px target', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpControl(tester, _disc(onTap: () => taps++), theme: _theme);
      final hit = hitBoxOf(find.byType(OffbeatDisc));
      expect(tester.getSize(hit), const Size(48, 48));
      expect(
        tester.getSemantics(hit),
        isSemantics(
          label: 'Open player. Salt in the Wiring by Mira Solanke',
          isLink: true,
        ),
      );
      await tester.tap(hit);
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('without artwork the round sleeve shows a disc, not a '
        'person', (tester) async {
      await pumpControl(
        tester,
        Center(
          child: OffbeatDisc(
            artwork: null,
            progress: 0,
            playing: false,
            title: 'Night Bus to Nowhere',
            artist: 'Juno Varela',
            onTap: () {},
          ),
        ),
        theme: _theme,
      );
      expect(find.byIcon(OffbeatIcons.disc3), findsOneWidget);
      expect(find.byIcon(OffbeatIcons.user), findsNothing);
    });

    testWidgets('progress outside 0–1 is clamped', (tester) async {
      await pumpControl(tester, _disc(progress: 1.7), theme: _theme);
      final paints = tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(OffbeatDisc),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(painterField<double>(paints, 'progress'), 1);
    });

    testWidgets('heroTag (WI-028): the turning sleeve is the Hero, not the '
        'ring', (tester) async {
      await pumpControl(
        tester,
        const Center(
          child: OffbeatDisc(
            artwork: TestImage(Color(0xFF0F4C5C)),
            progress: 0.38,
            playing: true,
            title: 'Salt in the Wiring',
            artist: 'Mira Solanke',
            onTap: null,
            heroTag: 'sleeve',
          ),
        ),
        theme: _theme,
      );
      final hero = tester.widget<Hero>(find.byType(Hero));
      expect(hero.tag, 'sleeve');
      // The rotation and the 40 px sleeve fly; the ring stays.
      expect(
        find.descendant(
          of: find.byType(Hero),
          matching: find.byType(RotationTransition),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(find.byType(Hero)), const Size.square(40));
    });

    testWidgets('no Hero without a heroTag', (tester) async {
      await pumpControl(tester, _disc(), theme: _theme);
      expect(find.byType(Hero), findsNothing);
    });
  });

  group('OffbeatEqBars', () {
    test('each bar runs 0.35 → 1 → 0.35 over 0.9 s, 0.3 s and 0.15 s '
        'behind the first', () {
      expect(OffbeatEqBars.scaleAt(0, 0), closeTo(0.35, 1e-5));
      expect(OffbeatEqBars.scaleAt(0.45, 0), closeTo(1, 1e-5));
      expect(OffbeatEqBars.scaleAt(0.9, 0), closeTo(0.35, 1e-5));
      expect(OffbeatEqBars.scaleAt(0.3, 1), closeTo(0.35, 1e-5));
      expect(OffbeatEqBars.scaleAt(0.75, 1), closeTo(1, 1e-5));
      expect(OffbeatEqBars.scaleAt(0.6, 2), closeTo(1, 1e-5));
      for (var t = 0.0; t < 2; t += 0.01) {
        for (var bar = 0; bar < 3; bar++) {
          final s = OffbeatEqBars.scaleAt(t, bar);
          expect(s, inInclusiveRange(0.35, 1));
        }
      }
    });

    testWidgets('three 3 px bars, 2 apart, 16 tall, in the accent; hidden '
        'from screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpControl(
        tester,
        const Center(child: OffbeatEqBars()),
        theme: accentTheme(dark: false),
      );
      expect(tester.getSize(find.byType(OffbeatEqBars)), const Size(13, 16));
      final paints = tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(OffbeatEqBars),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(painterField<Color>(paints, 'color'), lowTide.accentLight);
      expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
      handle.dispose();
    });

    testWidgets('move while playing, stop when paused, stand still with '
        'reduce motion', (tester) async {
      await pumpControl(
        tester,
        const Center(child: OffbeatEqBars()),
        theme: _theme,
      );
      expect(tester.hasRunningAnimations, isTrue);

      await pumpControl(
        tester,
        const Center(child: OffbeatEqBars(playing: false)),
        theme: _theme,
      );
      expect(tester.hasRunningAnimations, isFalse);

      await pumpControl(
        tester,
        const Center(child: OffbeatEqBars()),
        theme: _theme,
        disableAnimations: true,
      );
      expect(tester.hasRunningAnimations, isFalse);
      final paints = tester.widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(OffbeatEqBars),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(painterField<bool>(paints, 'still'), isTrue);
    });
  });
}
