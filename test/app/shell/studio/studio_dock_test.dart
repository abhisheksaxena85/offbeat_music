// WI-029 session 1: Studio's dock (`kit.js` `K.dockB`, artboard
// B-S31-Dock): the mini-player above the five-tab bar. Layout, states,
// actions, haptics, surface, sizes and text scales, on fictional data.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/shared/dock_playback.dart';
import 'package:offbeat_music/app/shells/studio/studio_dock.dart';
import 'package:offbeat_music/design/components/controls/pressable.dart';
import 'package:offbeat_music/design/components/music/artwork.dart';
import 'package:offbeat_music/design/components/music/frosted_surface.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/motion.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';

const _track = DockTrack(
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artwork: TestImage(Color(0xFF0F4C5C)),
);

const _nightBus = DockTrack(
  title: 'Night Bus to Nowhere',
  artist: 'Juno Varela',
  artwork: TestImage(Color(0xFF2E2A4F)),
);

const _labels = {
  ShellTab.home: 'Home',
  ShellTab.search: 'Search',
  ShellTab.library: 'Library',
  ShellTab.studio: 'Studio',
  ShellTab.you: 'You',
};

/// The dock as the shell places it: 12 px from the sides, 22 px from the
/// bottom.
Widget _placed(Widget dock) => Stack(
  children: [
    Positioned(
      left: StudioDock.sideMargin,
      right: StudioDock.sideMargin,
      bottom: StudioDock.bottomMargin,
      child: dock,
    ),
  ],
);

StudioDock _dock({
  ShellTab tab = ShellTab.home,
  DockTrack? track = _track,
  bool playing = true,
  bool title = false,
  double progress = 0.38,
  ValueChanged<ShellTab>? onTab,
  VoidCallback? onOpen,
  VoidCallback? onPlayPause,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
}) => StudioDock(
  currentTab: tab,
  onTabSelected: onTab ?? (_) {},
  track: track,
  playing: playing,
  progress: progress,
  showTrackTitle: title,
  onOpenPlayer: onOpen ?? () {},
  onPlayPause: onPlayPause ?? () {},
  onPrevious: onPrevious ?? () {},
  onNext: onNext ?? () {},
);

/// The drawn circle of the button labelled [label] (its first container).
Rect _circleOf(WidgetTester tester, String label) => tester.getRect(
  find
      .descendant(
        of: find.bySemanticsLabel(label),
        matching: find.byType(AnimatedContainer),
      )
      .first,
);

/// The corner radius of the play / pause button labelled [label].
double _radiusOf(WidgetTester tester, String label) {
  final container = tester.widget<Container>(
    find
        .descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(Container),
        )
        .first,
  );
  final shape =
      (container.decoration! as ShapeDecoration).shape
          as RoundedRectangleBorder;
  return (shape.borderRadius as BorderRadius).topLeft.x;
}

/// The progress line's played part (the box its [FractionallySizedBox]
/// sizes).
Finder get _played => find.descendant(
  of: find.descendant(
    of: find.byType(StudioDock),
    matching: find.byType(FractionallySizedBox),
  ),
  matching: find.byType(ColoredBox),
);

/// The haptic feedback asked for from now on, by type.
List<String> _recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      calls.add(call.arguments as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

void main() {
  group('StudioDock, playing (B-S31-Dock)', () {
    for (final MapEntry(key: name, value: dark) in {
      'dark': true,
      'light': false,
    }.entries) {
      testWidgets('$name: matches the artboard geometry at 390 px', (
        tester,
      ) async {
        await pumpControl(
          tester,
          _placed(_dock()),
          theme: accentTheme(dark: dark),
          disableAnimations: true,
        );
        final dock = tester.getRect(find.byType(StudioDock));
        // 366 × 126 inside a 1 px edge: the 60 px row, the 2 px line, the
        // 62 px tab bar; 12 / 22 px from the screen's edges.
        expect(dock, const Rect.fromLTWH(12, 844 - 22 - 126, 366, 126));
        final rowCentre = dock.top + 1 + 30;

        // The sleeve: 40 px, 10 px inside the edge, centred in the row.
        final sleeve = tester.getRect(find.byType(OffbeatArtwork));
        expect(sleeve.size, const Size.square(40));
        expect(sleeve.left, dock.left + 1 + 10);
        expect(sleeve.center.dy, rowCentre);
        // Title and artist 10 px after it.
        expect(
          tester.getTopLeft(find.text('Salt in the Wiring')).dx,
          sleeve.right + 10,
        );
        expect(find.text('Mira Solanke'), findsOneWidget);

        // Next, play / pause and previous: 44 px circles 10 px apart, the
        // last 6 px inside the edge, as drawn.
        final next = _circleOf(tester, 'Next track');
        final play = _circleOf(tester, 'Pause');
        final previous = _circleOf(tester, 'Previous track');
        for (final circle in [next, play, previous]) {
          expect(circle.size, const Size.square(44));
          expect(circle.center.dy, rowCentre);
        }
        expect(next.right, dock.right - 1 - 6);
        expect(play.right, next.left - 10);
        expect(previous.right, play.left - 10);

        // The progress line: under the row, 14 px in from both sides, 2 px.
        final line = tester.getRect(
          find.ancestor(of: _played, matching: find.byType(SizedBox)).first,
        );
        expect(line, Rect.fromLTRB(26 + 1, dock.top + 61, 363, dock.top + 63));
        expect(tester.getSize(_played).width, closeTo(336 * 0.38, 0.01));

        // Five tabs sharing the bar, 6 px in from the sides, 56 px high.
        final tabs = [
          for (final label in _labels.values)
            tester.getRect(find.bySemanticsLabel(label)),
        ];
        expect(tabs.first.left, dock.left + 1 + 6);
        expect(tabs.last.right, dock.right - 1 - 6);
        for (final tab in tabs) {
          expect(tab.width, closeTo((364 - 12) / 5, 0.01));
          expect(tab.height, 56);
          expect(tab.top, dock.top + 1 + 62 + 2);
        }
        // The icon's 52 × 28 pill, 3 px above the name.
        final pill = tester.getRect(
          find
              .descendant(
                of: find.bySemanticsLabel('Home'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        expect(pill.size, const Size(52, 28));
        expect(tester.getTopLeft(find.text('Home')).dy, pill.bottom + 3);
      });

      testWidgets('$name: accent on the open tab, the button and the line '
          'only', (tester) async {
        await pumpControl(
          tester,
          _placed(_dock()),
          theme: accentTheme(dark: dark),
          disableAnimations: true,
        );
        final t = tokensAt(tester, find.byType(StudioDock));
        final accent = dark ? lowTide.accentDark : lowTide.accentLight;
        expect(
          fillOf(tester, find.bySemanticsLabel('Home')),
          accent.withValues(alpha: dark ? 0.16 : 0.12),
        );
        for (final label in ['Search', 'Library', 'Studio', 'You']) {
          // The soft accent at 0 %, so the colour fades without going grey.
          expect(fillOf(tester, find.bySemanticsLabel(label))!.a, 0);
          expect(tester.widget<Text>(find.text(label)).style!.color, t.text2);
        }
        expect(tester.widget<Text>(find.text('Home')).style!.color, accent);
        // The primary fill: the accent with on-accent ink in dark, Ink with
        // Bone in light (owner decision 2026-11-30).
        expect(
          fillOf(tester, find.bySemanticsLabel('Pause')),
          dark ? lowTide.accentDark : t.text1,
        );
        // Previous and next: no fill, text-1 glyphs.
        for (final label in ['Previous track', 'Next track']) {
          expect(fillOf(tester, find.bySemanticsLabel(label))!.a, 0);
        }
        final played = tester.widget<ColoredBox>(_played);
        expect(played.color, accent);
        final rest = tester.widget<ColoredBox>(
          find.ancestor(of: _played, matching: find.byType(ColoredBox)).first,
        );
        expect(rest.color, t.surface3);
      });

      testWidgets('$name: every target at least 48 × 48, all labelled', (
        tester,
      ) async {
        await pumpControl(
          tester,
          _placed(_dock()),
          theme: accentTheme(dark: dark),
          disableAnimations: true,
        );
        for (final label in ['Previous track', 'Pause', 'Next track']) {
          expect(
            tester.getSize(find.bySemanticsLabel(label)),
            const Size.square(48),
            reason: label,
          );
        }
        for (final label in _labels.values) {
          final size = tester.getSize(find.bySemanticsLabel(label));
          expect(size.width, greaterThanOrEqualTo(48), reason: label);
          expect(size.height, greaterThanOrEqualTo(48), reason: label);
        }
        final link = find.bySemanticsLabel(
          'Open player. Salt in the Wiring by Mira Solanke',
        );
        expect(tester.getSize(link).height, 48);
        expect(
          tester.getSemantics(link),
          matchesSemantics(
            label: 'Open player. Salt in the Wiring by Mira Solanke',
            isLink: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        expect(find.bySemanticsLabel('Main'), findsOneWidget);
      });
    }

    testWidgets('tabs, the track and the transport act', (tester) async {
      final opened = <ShellTab>[];
      final calls = <String>[];
      await pumpControl(
        tester,
        _placed(
          _dock(
            onTab: opened.add,
            onOpen: () => calls.add('open'),
            onPlayPause: () => calls.add('play/pause'),
            onPrevious: () => calls.add('previous'),
            onNext: () => calls.add('next'),
          ),
        ),
        theme: accentTheme(),
        disableAnimations: true,
      );
      for (final label in _labels.values) {
        await tester.tap(find.bySemanticsLabel(label));
      }
      expect(opened, StudioDock.tabs);
      await tester.tap(find.text('Salt in the Wiring'));
      await tester.tap(find.bySemanticsLabel('Previous track'));
      await tester.tap(find.bySemanticsLabel('Pause'));
      await tester.tap(find.bySemanticsLabel('Next track'));
      expect(calls, ['open', 'previous', 'play/pause', 'next']);
    });

    testWidgets('the open tab is read as selected', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock(tab: ShellTab.studio)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      for (final MapEntry(key: tab, value: label) in _labels.entries) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          matchesSemantics(
            label: label,
            isButton: true,
            hasSelectedState: true,
            isSelected: tab == ShellTab.studio,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
          reason: label,
        );
      }
    });
  });

  group('StudioDock, states (B-S31-Dock)', () {
    testWidgets('paused: play, and the button squares off', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock(tab: ShellTab.library, playing: false)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
      expect(find.bySemanticsLabel('Pause'), findsNothing);
      expect(_radiusOf(tester, 'Play'), 14);
    });

    testWidgets('playing: pause on a round button', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(_radiusOf(tester, 'Pause'), 22);
    });

    testWidgets('play → pause morphs the shape over 220 ms', (tester) async {
      final playing = ValueNotifier(true);
      addTearDown(playing.dispose);
      await pumpControl(
        tester,
        _placed(
          ValueListenableBuilder(
            valueListenable: playing,
            builder: (context, value, _) => _dock(playing: value),
          ),
        ),
        theme: accentTheme(),
      );
      playing.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(_radiusOf(tester, 'Play'), inExclusiveRange(14, 22));
      await tester.pump(const Duration(milliseconds: 120));
      expect(_radiusOf(tester, 'Play'), 14);
    });

    testWidgets('reduce motion: no morph', (tester) async {
      final playing = ValueNotifier(true);
      addTearDown(playing.dispose);
      await pumpControl(
        tester,
        _placed(
          ValueListenableBuilder(
            valueListenable: playing,
            builder: (context, value, _) => _dock(playing: value),
          ),
        ),
        theme: accentTheme(),
        disableAnimations: true,
      );
      playing.value = false;
      await tester.pump();
      expect(_radiusOf(tester, 'Play'), 14);
      await tester.pump(OffbeatMotion.micro);
    });

    testWidgets('the line follows the progress', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock(progress: 0.02)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(tester.getSize(_played).width, closeTo(336 * 0.02, 0.01));
    });

    testWidgets('casting (WI-063): the line reads "Artist · On <device>", '
        'and screen readers hear it', (tester) async {
      await pumpControl(
        tester,
        _placed(
          _dock(
            track: const DockTrack(
              title: 'Salt in the Wiring',
              artist: 'Mira Solanke',
              castingTo: 'Living room TV',
            ),
          ),
        ),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(find.text('Mira Solanke · On Living room TV'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Open player. Salt in the Wiring by Mira Solanke · On Living room TV',
        ),
        findsOneWidget,
      );
    });

    test('artistLine: the artist alone, or the device after it (alone when '
        'the artist is unknown)', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(StudioDock.artistLine(l10n, _track), 'Mira Solanke');
      expect(
        StudioDock.artistLine(
          l10n,
          const DockTrack(title: 't', artist: '', castingTo: 'Kitchen'),
        ),
        'On Kitchen',
      );
    });

    testWidgets('track changed: "Now playing" in place of the artist, '
        'announced', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock(track: _nightBus, title: true, progress: 0.02)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(find.text('Night Bus to Nowhere'), findsOneWidget);
      expect(find.text('Now playing'), findsOneWidget);
      expect(find.text('Juno Varela'), findsNothing);
      final region = find.ancestor(
        of: find.bySemanticsLabel(
          'Open player. Night Bus to Nowhere by Juno Varela',
        ),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.liveRegion ?? false),
        ),
      );
      expect(region, findsOneWidget);
      // The tabs stay.
      for (final label in _labels.values) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
    });

    testWidgets('a new track cross-fades in over 220 ms', (tester) async {
      final track = ValueNotifier(_track);
      addTearDown(track.dispose);
      await pumpControl(
        tester,
        _placed(
          ValueListenableBuilder(
            valueListenable: track,
            builder: (context, value, _) => _dock(track: value),
          ),
        ),
        theme: accentTheme(),
      );
      track.value = _nightBus;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      // Both, mid-fade.
      expect(find.text('Salt in the Wiring'), findsOneWidget);
      expect(find.text('Night Bus to Nowhere'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump();
      expect(find.text('Salt in the Wiring'), findsNothing);
      expect(find.text('Night Bus to Nowhere'), findsOneWidget);
    });

    testWidgets('"Now playing" → the artist again (a 120 ms fade with '
        'reduce motion)', (tester) async {
      final title = ValueNotifier(true);
      addTearDown(title.dispose);
      await pumpControl(
        tester,
        _placed(
          ValueListenableBuilder(
            valueListenable: title,
            builder: (context, value, _) => _dock(title: value),
          ),
        ),
        theme: accentTheme(),
        disableAnimations: true,
      );
      title.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Now playing'), findsOneWidget);
      expect(find.text('Mira Solanke'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 70));
      await tester.pump();
      expect(find.text('Now playing'), findsNothing);
      expect(find.text('Mira Solanke'), findsOneWidget);
    });

    testWidgets('nothing queued: navigation only', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock(tab: ShellTab.studio, track: null)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      // 62 px tab bar inside the 1 px edge, as wide as before.
      expect(
        tester.getRect(find.byType(StudioDock)),
        const Rect.fromLTWH(12, 844 - 22 - 64, 366, 64),
      );
      for (final label in _labels.values) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
      expect(find.bySemanticsLabel(RegExp('^Open player')), findsNothing);
      for (final label in ['Play', 'Pause', 'Previous track', 'Next track']) {
        expect(find.bySemanticsLabel(label), findsNothing, reason: label);
      }
      expect(_played, findsNothing);
    });
  });

  group('StudioDock, swipes (next / previous)', () {
    Finder link() => find.bySemanticsLabel(RegExp('^Open player'));

    Future<List<String>> pumpSwipeable(
      WidgetTester tester, {
      bool reduceMotion = false,
    }) async {
      final calls = <String>[];
      await pumpControl(
        tester,
        _placed(
          _dock(
            onOpen: () => calls.add('open'),
            onPlayPause: () => calls.add('play/pause'),
            onPrevious: () => calls.add('previous'),
            onNext: () => calls.add('next'),
          ),
        ),
        theme: accentTheme(),
        disableAnimations: reduceMotion,
      );
      return calls;
    }

    testWidgets('left: next; right: previous', (tester) async {
      final calls = await pumpSwipeable(tester);
      await tester.drag(link(), const Offset(-100, 0));
      await tester.pumpAndSettle();
      expect(calls, ['next']);
      await tester.drag(link(), const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(calls, ['next', 'previous']);
    });

    testWidgets('the track follows the finger, then eases back', (
      tester,
    ) async {
      final calls = await pumpSwipeable(tester);
      final rest = tester.getTopLeft(find.byType(OffbeatArtwork)).dx;
      final gesture = await tester.startGesture(tester.getCenter(link()));
      // The drag starts where it passes the slop; from there the content
      // moves with the finger.
      await gesture.moveBy(const Offset(-20, 0));
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump();
      final moved = tester.getTopLeft(find.byType(OffbeatArtwork)).dx;
      expect(moved, rest - 30);
      // The buttons stay.
      expect(
        tester.getRect(find.bySemanticsLabel('Next track')).right,
        378 - 1 - 4,
      );
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      final easing = tester.getTopLeft(find.byType(OffbeatArtwork)).dx;
      expect(easing, inExclusiveRange(moved, rest));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(OffbeatArtwork)).dx, rest);
      // 30 px slowly is not a swipe.
      expect(calls, isEmpty);
    });

    testWidgets('a fling shorter than the swipe distance counts', (
      tester,
    ) async {
      final calls = await pumpSwipeable(tester);
      // 60 px: 18 px of slop, then 42, under the 48 px swipe distance.
      await tester.fling(link(), const Offset(60, 0), 1000);
      await tester.pumpAndSettle();
      expect(calls, ['previous']);
    });

    testWidgets('a swipe that starts on a button changes the track and '
        'does not press it', (tester) async {
      final calls = await pumpSwipeable(tester);
      await tester.drag(find.bySemanticsLabel('Pause'), const Offset(-100, 0));
      await tester.pumpAndSettle();
      expect(calls, ['next']);
    });

    testWidgets('a vertical drag is no swipe; a tap still opens the player', (
      tester,
    ) async {
      final calls = await pumpSwipeable(tester);
      await tester.drag(link(), const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      await tester.tap(link());
      expect(calls, ['open']);
    });

    testWidgets('reduce motion: the track stays put, the swipe counts', (
      tester,
    ) async {
      final calls = await pumpSwipeable(tester, reduceMotion: true);
      final rest = tester.getTopLeft(find.byType(OffbeatArtwork)).dx;
      final gesture = await tester.startGesture(tester.getCenter(link()));
      await gesture.moveBy(const Offset(-20, 0));
      await gesture.moveBy(const Offset(-80, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.byType(OffbeatArtwork)).dx, rest);
      await gesture.up();
      await tester.pump();
      expect(calls, ['next']);
    });

    testWidgets('right to left: the directions swap', (tester) async {
      final calls = <String>[];
      await pumpControl(
        tester,
        Directionality(
          textDirection: TextDirection.rtl,
          child: _placed(
            _dock(
              onPrevious: () => calls.add('previous'),
              onNext: () => calls.add('next'),
            ),
          ),
        ),
        theme: accentTheme(),
        disableAnimations: true,
      );
      await tester.drag(link(), const Offset(100, 0));
      await tester.pump();
      expect(calls, ['next']);
    });
  });

  group('StudioDock, the sleeve as a Hero', () {
    testWidgets('the sleeve carries the tag; none without one', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(find.byType(Hero), findsNothing);
      await pumpControl(
        tester,
        _placed(
          StudioDock(
            currentTab: ShellTab.home,
            onTabSelected: (_) {},
            track: _track,
            sleeveHeroTag: 'sleeve',
          ),
        ),
        theme: accentTheme(),
        disableAnimations: true,
      );
      final hero = tester.widget<Hero>(find.byType(Hero));
      expect(hero.tag, 'sleeve');
      expect(hero.child, isA<OffbeatArtwork>());
      expect((hero.child as OffbeatArtwork).size, 40);
    });

    testWidgets('while tracks cross-fade, only the new sleeve is the Hero', (
      tester,
    ) async {
      final track = ValueNotifier(_track);
      addTearDown(track.dispose);
      await pumpControl(
        tester,
        _placed(
          ValueListenableBuilder(
            valueListenable: track,
            builder: (context, value, _) => StudioDock(
              currentTab: ShellTab.home,
              onTabSelected: (_) {},
              track: value,
              sleeveHeroTag: 'sleeve',
            ),
          ),
        ),
        theme: accentTheme(),
      );
      track.value = _nightBus;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(find.byType(Hero), findsNWidgets(2));
      // The nearest HeroMode above the track's sleeve.
      bool enabled(DockTrack t) => tester
          .widget<HeroMode>(
            find
                .ancestor(
                  of: find.descendant(
                    of: find.byWidgetPredicate(
                      (w) => w is Row && w.key == ValueKey(t),
                    ),
                    matching: find.byType(Hero),
                  ),
                  matching: find.byType(HeroMode),
                )
                .first,
          )
          .enabled;
      expect(enabled(_nightBus), isTrue);
      expect(enabled(_track), isFalse);
      await tester.pumpAndSettle();
    });
  });

  group('StudioDock, haptics', () {
    testWidgets('a tab change ticks; the open tab does not', (tester) async {
      final haptics = _recordHaptics(tester);
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      await tester.tap(find.bySemanticsLabel('Home'));
      expect(haptics, isEmpty);
      await tester.tap(find.bySemanticsLabel('You'));
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('play / pause gives a light tap; previous and next none', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      await tester.tap(find.bySemanticsLabel('Previous track'));
      await tester.tap(find.bySemanticsLabel('Next track'));
      expect(haptics, isEmpty);
      await tester.tap(find.bySemanticsLabel('Pause'));
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });
  });

  group('StudioDock, surface', () {
    testWidgets('translucent over a blur by default', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      final filter = tester.widget<BackdropFilter>(
        find.descendant(
          of: find.byType(StudioDock),
          matching: find.byType(BackdropFilter),
        ),
      );
      expect(filter.filter, isA<ImageFilter>());
      expect(
        tester
            .widget<ColoredBox>(
              find
                  .descendant(
                    of: find.byType(OffbeatFrostedSurface),
                    matching: find.byType(ColoredBox),
                  )
                  .first,
            )
            .color,
        OffbeatColors.dark.surface2.withValues(alpha: 0.78),
      );
      // 28 px corners.
      final clip = tester.widget<ClipPath>(
        find.descendant(
          of: find.byType(StudioDock),
          matching: find.byType(ClipPath),
        ),
      );
      final shape =
          (clip.clipper! as ShapeBorderClipper).shape as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(28));
    });

    testWidgets('solid with reduce transparency (high contrast)', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(
        find.descendant(
          of: find.byType(StudioDock),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<ColoredBox>(
              find
                  .descendant(
                    of: find.byType(OffbeatFrostedSurface),
                    matching: find.byType(ColoredBox),
                  )
                  .first,
            )
            .color,
        OffbeatColors.dark.surface2,
      );
    });
  });

  group('StudioDock, sizes and text scales', () {
    final states = <String, StudioDock Function(ShellTab)>{
      'playing': (tab) => _dock(tab: tab),
      'paused': (tab) => _dock(tab: tab, playing: false),
      'track changed': (tab) => _dock(tab: tab, track: _nightBus, title: true),
      'nothing queued': (tab) => _dock(tab: tab, track: null),
    };
    for (final size in screenSizes) {
      for (final scale in textScales) {
        for (final MapEntry(key: state, value: build) in states.entries) {
          testWidgets('${size.width.toInt()} × ${size.height.toInt()}, '
              'text ×$scale, $state: no overflow', (tester) async {
            await pumpControl(
              tester,
              _placed(build(ShellTab.library)),
              theme: accentTheme(),
              size: size,
              textScale: scale,
              disableAnimations: true,
            );
            expect(tester.takeException(), isNull);
            final bar = tester.getRect(find.bySemanticsLabel('Main'));
            expect(bar.width, size.width - 24);
            expect(bar.bottom, size.height - 22);
            final queued = state != 'nothing queued';
            final labels = [
              ..._labels.values,
              if (queued) ...['Previous track', 'Next track'],
              if (state == 'paused') 'Play',
              if (queued && state != 'paused') 'Pause',
            ];
            for (final label in labels) {
              final r = tester.getRect(find.bySemanticsLabel(label));
              expect(r.left, greaterThanOrEqualTo(bar.left), reason: label);
              expect(r.right, lessThanOrEqualTo(bar.right), reason: label);
              expect(r.top, greaterThanOrEqualTo(bar.top), reason: label);
              expect(r.bottom, lessThanOrEqualTo(bar.bottom), reason: label);
            }
            // Every tab's name is drawn whole (scaled down when it has to
            // be, never cut).
            for (final label in _labels.values) {
              final text = tester.getRect(find.text(label));
              final tab = tester.getRect(find.bySemanticsLabel(label));
              expect(text.left, greaterThanOrEqualTo(tab.left), reason: label);
              expect(text.right, lessThanOrEqualTo(tab.right), reason: label);
            }
            // ... and never runs into the next one: at least 4 px apart
            // (WI-051: at 2.0 on a 360 px phone they read
            // "HomeSearchLibraryStudio").
            final names = [
              for (final label in _labels.values)
                tester.getRect(find.text(label)),
            ];
            for (var i = 1; i < names.length; i++) {
              expect(
                names[i].left - names[i - 1].right,
                greaterThanOrEqualTo(4 - 1e-9),
                reason:
                    '${_labels.values.elementAt(i - 1)} | '
                    '${_labels.values.elementAt(i)}',
              );
            }
          });
        }
      }
    }
  });

  test('the pressable keeps its 48 px floor', () {
    expect(OffbeatPressable.minTarget, 48);
  });
}
