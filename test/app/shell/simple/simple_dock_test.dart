// WI-028: the fused dock (`kit.js` `K.dockA`, artboard A-S31-Dock): layout
// (session 1), states, morph, tabs and haptics (session 2), on fictional
// data.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/shared/dock_playback.dart';
import 'package:offbeat_music/app/shells/simple/simple_dock.dart';
import 'package:offbeat_music/design/components/controls/pressable.dart';
import 'package:offbeat_music/design/components/music/disc.dart';
import 'package:offbeat_music/design/components/music/frosted_surface.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/motion.dart';

import '../../../design/components/controls/harness.dart';
import '../../../design/components/music/support.dart';

const _track = DockTrack(
  title: 'Salt in the Wiring',
  artist: 'Mira Solanke',
  artwork: TestImage(Color(0xFF0F4C5C)),
);

/// The dock as the shell places it: 16 px from the sides, 22 px from the
/// bottom.
Widget _placed(Widget dock) => Stack(
  children: [
    Positioned(
      left: SimpleDock.sideMargin,
      right: SimpleDock.sideMargin,
      bottom: SimpleDock.bottomMargin,
      child: dock,
    ),
  ],
);

SimpleDock _dock({
  ShellTab tab = ShellTab.home,
  DockTrack? track = _track,
  bool playing = true,
  bool title = false,
  ValueChanged<ShellTab>? onTab,
  VoidCallback? onOpen,
  VoidCallback? onPlayPause,
}) => SimpleDock(
  currentTab: tab,
  onTabSelected: onTab ?? (_) {},
  track: track,
  playing: playing,
  progress: 0.38,
  showTrackTitle: title,
  onOpenPlayer: onOpen ?? () {},
  onPlayPause: onPlayPause ?? () {},
);

Finder get _playButton => find.bySemanticsLabel('Pause');

void main() {
  group('SimpleDock, playing (A-S31-Dock)', () {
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
        final dock = tester.getRect(find.byType(SimpleDock));
        // 358 × 66: 64 px bar inside a 1 px edge, 16 / 22 px from the edges.
        expect(dock, const Rect.fromLTWH(16, 844 - 22 - 66, 358, 66));

        // Open tab first, a 48 px pill starting 8 px inside the bar.
        final pill = tester.getRect(
          find.ancestor(
            of: find.text('Home'),
            matching: find.byType(OffbeatPressable),
          ),
        );
        expect(pill.left, dock.left + 1 + 8);
        expect(pill.height, 48);
        expect(pill.center.dy, dock.center.dy);

        // The play circle (44) 8 px inside the bar's end; the disc (48) 4 px
        // before it.
        final circle = tester.getRect(
          find
              .descendant(of: _playButton, matching: find.byType(Container))
              .first,
        );
        expect(circle.size, const Size.square(44));
        expect(circle.right, dock.right - 1 - 8);
        final disc = tester.getRect(find.byType(OffbeatDisc));
        expect(disc.size, const Size.square(48));
        expect(disc.right, circle.left - 4);
        expect(circle.center.dy, dock.center.dy);
      });

      testWidgets('$name: tabs, sleeve and button read and act', (
        tester,
      ) async {
        final opened = <ShellTab>[];
        var player = 0, toggles = 0;
        await pumpControl(
          tester,
          _placed(
            _dock(
              onTab: opened.add,
              onOpen: () => player++,
              onPlayPause: () => toggles++,
            ),
          ),
          theme: accentTheme(dark: dark),
          disableAnimations: true,
        );
        // The open tab shows its label; the others are read by name.
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Search'), findsNothing);
        for (final label in ['Home', 'Search', 'Library']) {
          expect(find.bySemanticsLabel(label), findsOneWidget);
        }
        expect(
          tester.getSemantics(find.bySemanticsLabel('Home')),
          matchesSemantics(
            label: 'Home',
            isButton: true,
            hasSelectedState: true,
            isSelected: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        expect(find.bySemanticsLabel('Main'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            'Open player. Salt in the Wiring by Mira Solanke',
          ),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel('Library'));
        await tester.tap(find.byType(OffbeatDisc));
        await tester.tap(_playButton);
        expect(opened, [ShellTab.library]);
        expect(player, 1);
        expect(toggles, 1);
      });

      testWidgets('$name: play / pause is 48 × 48 and labelled', (
        tester,
      ) async {
        await pumpControl(
          tester,
          _placed(_dock()),
          theme: accentTheme(dark: dark),
          disableAnimations: true,
        );
        expect(tester.getSize(_playButton), const Size.square(48));
        for (final label in ['Home', 'Search', 'Library']) {
          final size = tester.getSize(find.bySemanticsLabel(label));
          expect(size.height, greaterThanOrEqualTo(48));
          expect(size.width, greaterThanOrEqualTo(48));
        }
        expect(
          tester.getSize(find.bySemanticsLabel(RegExp('^Open player'))),
          const Size.square(48),
        );
      });

      testWidgets('$name: accent on the open tab and the button only', (
        tester,
      ) async {
        await pumpControl(
          tester,
          _placed(_dock()),
          theme: accentTheme(dark: dark),
          disableAnimations: true,
        );
        final t = tokensAt(tester, find.byType(SimpleDock));
        final accent = dark ? lowTide.accentDark : lowTide.accentLight;
        Color fillOfTab(String label) => decorationColor(
          tester
              .widget<Container>(
                find
                    .descendant(
                      of: find.bySemanticsLabel(label),
                      matching: find.byType(Container),
                    )
                    .first,
              )
              .decoration,
        )!;
        expect(fillOfTab('Home'), accent.withValues(alpha: dark ? 0.16 : 0.12));
        // The soft accent at 0 %, so the colour fades without going grey.
        expect(fillOfTab('Search').a, 0);
        // The primary fill: the accent with on-accent ink in dark, Ink with
        // Bone in light (owner decision 2026-11-30).
        expect(fillOfTab('Pause'), dark ? lowTide.accentDark : t.text1);
      });
    }
  });

  group('SimpleDock, states (A-S31-Dock)', () {
    testWidgets('paused: the sleeve stops and the button squares off', (
      tester,
    ) async {
      await pumpControl(
        tester,
        _placed(_dock(playing: false)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
      expect(find.bySemanticsLabel('Pause'), findsNothing);
      expect(_radiusOf(tester, 'Play'), 14);
      expect(
        tester.widget<OffbeatDisc>(find.byType(OffbeatDisc)).playing,
        isFalse,
      );
    });

    testWidgets('playing: round button, turning sleeve', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(_radiusOf(tester, 'Pause'), 22);
      expect(
        tester.widget<OffbeatDisc>(find.byType(OffbeatDisc)).playing,
        isTrue,
      );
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
      final mid = _radiusOf(tester, 'Play');
      expect(mid, inExclusiveRange(14, 22));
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

    testWidgets('track changed: the open tab, "Now playing" and the title', (
      tester,
    ) async {
      await pumpControl(
        tester,
        _placed(_dock(tab: ShellTab.search, title: true)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      expect(find.text('Now playing'), findsOneWidget);
      expect(find.text('Salt in the Wiring'), findsOneWidget);
      // Only the open tab, as a 48 px circle on the soft accent.
      expect(find.bySemanticsLabel('Home'), findsNothing);
      expect(find.bySemanticsLabel('Library'), findsNothing);
      final tab = tester.getRect(find.bySemanticsLabel('Search'));
      expect(tab.size, const Size.square(48));
      expect(find.text('Search'), findsNothing);
      // The title column: 4 px gap, 8 px padding.
      expect(tester.getRect(find.text('Now playing')).left, tab.right + 12);
      expect(
        tester.getRect(find.text('Salt in the Wiring')).left,
        tab.right + 12,
      );
      // Still the player on the right.
      expect(find.byType(OffbeatDisc), findsOneWidget);
      expect(find.bySemanticsLabel('Pause'), findsOneWidget);
    });

    testWidgets('track changed: a long title is cut, nothing overflows', (
      tester,
    ) async {
      await pumpControl(
        tester,
        _placed(
          _dock(
            title: true,
            track: const DockTrack(
              title: 'A very long title that cannot fit in the dock at all',
              artist: 'Test Artist',
            ),
          ),
        ),
        theme: accentTheme(),
        size: const Size(360, 640),
        textScale: 2,
        disableAnimations: true,
      );
      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(
        find.text('A very long title that cannot fit in the dock at all'),
      );
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    testWidgets('track changed → tabs again (a 120 ms fade)', (tester) async {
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
      // Mid-fade: both, the title on its way out.
      expect(find.text('Now playing'), findsOneWidget);
      // 120 ms of fade (from the frame after the change), then the switcher
      // drops it.
      await tester.pump(OffbeatMotion.micro);
      await tester.pump();
      expect(find.text('Now playing'), findsNothing);
      for (final label in _labels.values) {
        expect(find.bySemanticsLabel(label), findsOneWidget);
      }
    });

    testWidgets('nothing queued: navigation only, centred, one width', (
      tester,
    ) async {
      final widths = <double>{};
      for (final tab in SimpleDock.tabs) {
        await pumpControl(
          tester,
          _placed(_dock(tab: tab, track: null)),
          theme: accentTheme(),
          disableAnimations: true,
        );
        expect(find.byType(OffbeatDisc), findsNothing);
        expect(find.bySemanticsLabel('Play'), findsNothing);
        expect(find.bySemanticsLabel('Pause'), findsNothing);
        final bar = tester.getRect(find.bySemanticsLabel('Main'));
        expect(bar.center.dx, 195);
        expect(bar.width, lessThan(358));
        // Tabs centred: as much room before the first as after the last.
        final first = tester.getRect(find.bySemanticsLabel('Home'));
        final last = tester.getRect(find.bySemanticsLabel('Library'));
        expect(first.left - bar.left, closeTo(bar.right - last.right, 0.01));
        widths.add(bar.width);
      }
      expect(widths, hasLength(1), reason: 'the bar keeps its width');
    });

    testWidgets('a tab change grows the pill over 220 ms', (tester) async {
      final tab = ValueNotifier(ShellTab.home);
      addTearDown(tab.dispose);
      await pumpControl(
        tester,
        _placed(
          ValueListenableBuilder(
            valueListenable: tab,
            builder: (context, value, _) => _dock(tab: value, track: null),
          ),
        ),
        theme: accentTheme(),
      );
      tab.value = ShellTab.library;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      final mid = tester.getSize(find.bySemanticsLabel('Library')).width;
      await tester.pump(const Duration(milliseconds: 120));
      final end = tester.getSize(find.bySemanticsLabel('Library')).width;
      expect(mid, inExclusiveRange(48, end));
      expect(tester.getSize(find.bySemanticsLabel('Home')).width, 48);
    });
  });

  group('SimpleDock, haptics', () {
    testWidgets('a tab change ticks; the open tab does not', (tester) async {
      final haptics = _recordHaptics(tester);
      final opened = <ShellTab>[];
      await pumpControl(
        tester,
        _placed(_dock(onTab: opened.add)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      await tester.tap(find.bySemanticsLabel('Home'));
      expect(haptics, isEmpty);
      await tester.tap(find.bySemanticsLabel('Search'));
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      expect(opened, [ShellTab.home, ShellTab.search]);
    });

    testWidgets('play / pause gives a light tap', (tester) async {
      final haptics = _recordHaptics(tester);
      var toggles = 0;
      await pumpControl(
        tester,
        _placed(_dock(onPlayPause: () => toggles++)),
        theme: accentTheme(),
        disableAnimations: true,
      );
      await tester.tap(find.bySemanticsLabel('Pause'));
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      expect(toggles, 1);
    });
  });

  group('SimpleDock, surface', () {
    testWidgets('translucent over a blur by default', (tester) async {
      await pumpControl(
        tester,
        _placed(_dock()),
        theme: accentTheme(),
        disableAnimations: true,
      );
      final filter = tester.widget<BackdropFilter>(
        find.descendant(
          of: find.byType(SimpleDock),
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
          of: find.byType(SimpleDock),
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

  group('SimpleDock, sizes and text scales', () {
    final states = <String, SimpleDock Function(ShellTab)>{
      'playing': (tab) => _dock(tab: tab),
      'paused': (tab) => _dock(tab: tab, playing: false),
      'track changed': (tab) => _dock(tab: tab, title: true),
      'nothing queued': (tab) => _dock(tab: tab, track: null),
    };
    for (final size in screenSizes) {
      for (final scale in textScales) {
        for (final MapEntry(key: state, value: build) in states.entries) {
          for (final tab in SimpleDock.tabs) {
            testWidgets('${size.width.toInt()} × ${size.height.toInt()}, '
                'text ×$scale, $state, ${tab.name} open: no overflow', (
              tester,
            ) async {
              await pumpControl(
                tester,
                _placed(build(tab)),
                theme: accentTheme(),
                size: size,
                textScale: scale,
                disableAnimations: true,
              );
              expect(tester.takeException(), isNull);
              final bar = tester.getRect(find.bySemanticsLabel('Main'));
              expect(bar.height, 66);
              expect(bar.width, lessThanOrEqualTo(size.width - 32));
              expect(bar.center.dx, size.width / 2);
              // Everything inside the bar, and the open tab always read by
              // name (also when its label has no room).
              final labels = [
                if (state == 'track changed')
                  _labels[tab]!
                else
                  ..._labels.values,
                if (state == 'paused') 'Play',
                if (state == 'playing' || state == 'track changed') 'Pause',
              ];
              for (final label in labels) {
                final r = tester.getRect(find.bySemanticsLabel(label));
                expect(r.left, greaterThanOrEqualTo(bar.left), reason: label);
                expect(r.right, lessThanOrEqualTo(bar.right), reason: label);
              }
              expect(find.bySemanticsLabel(_labels[tab]!), findsOneWidget);
            });
          }
        }
      }
    }

    testWidgets('the open tab drops its label when it does not fit', (
      tester,
    ) async {
      await pumpControl(
        tester,
        _placed(_dock(tab: ShellTab.library)),
        theme: accentTheme(),
        size: const Size(360, 640),
        textScale: 2,
        disableAnimations: true,
      );
      expect(find.text('Library'), findsNothing);
      expect(
        tester.getSize(find.bySemanticsLabel('Library')),
        const Size.square(48),
      );
    });
  });
}

const _labels = {
  ShellTab.home: 'Home',
  ShellTab.search: 'Search',
  ShellTab.library: 'Library',
};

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
