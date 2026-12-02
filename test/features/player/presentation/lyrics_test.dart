// Lyrics (S-33, WI-037 session 3) in the app on fakes, both modes: the
// Lyrics tab of the Up Next sheet with synced lyrics (current line in the
// accent, sung lines in text-3, coming lines in text-2, tap a line to
// seek, the current line slid to the reading position), plain lyrics, no
// lyrics; Studio's "Share lines" (→ S-38) and no Translate (ADR-008);
// layout at two sizes × two text scales. Fictional lyrics.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyrics_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyrics_parts.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_parts.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/controls/harness.dart';
import '../../library/data/seeded_library.dart';
import 'now_playing_app.dart';
import 'now_playing_support.dart';

/// Twenty timed lines, one every 5 s from 0:05 (fictional), with a break.
final String _synced = [
  for (var i = 1; i <= 20; i++)
    i == 10
        ? '[00:${(i * 5).toString().padLeft(2, '0')}]'
        : '[${_mmss(i * 5)}]Line $i of the night bus',
].join('\n');

String _mmss(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
    '${(seconds % 60).toString().padLeft(2, '0')}.00';

void main() {
  Future<NowPlayingApp> openLyrics(
    WidgetTester tester,
    AppMode mode, {
    String? lyrics,
    Size size = artboardPhone,
  }) async {
    useScreen(tester, size);
    final app = await NowPlayingApp.launch(tester, mode);
    if (lyrics != null) {
      app.app.source.lyricsText[seedTrackId(0, 0)] = lyrics;
    }
    await app.open();
    app.router.go('${app.nowPlaying}/lyrics');
    await app.settleAll();
    expect(find.byType(UpNextSheet), findsOneWidget);
    return app;
  }

  /// [text] in the sheet (Now Playing under it shows lyrics too).
  Finder inSheet(String text) =>
      find.descendant(of: find.byType(UpNextSheet), matching: find.text(text));

  Color? colourOf(WidgetTester tester, String text) => tester
      .widget<AnimatedDefaultTextStyle>(
        find
            .ancestor(
              of: inSheet(text),
              matching: find.byType(AnimatedDefaultTextStyle),
            )
            .first,
      )
      .style
      .color;

  Color accentAt(WidgetTester tester, String text) =>
      Theme.of(tester.element(inSheet(text))).colorScheme.primary;

  for (final mode in AppMode.values) {
    final studio = mode == AppMode.studio;
    group(mode.name, () {
      testWidgets('synced: the current line in the accent, sung lines in '
          'text-3, coming ones in text-2', (tester) async {
        final app = await openLyrics(tester, mode, lyrics: _synced);
        // Before the first line: every line is still to come.
        expect(
          colourOf(tester, 'Line 1 of the night bus'),
          OffbeatColors.dark.text2,
        );
        await app.app.handler.seek(const Duration(seconds: 16));
        await app.settleAll();
        expect(
          colourOf(tester, 'Line 3 of the night bus'),
          accentAt(tester, 'Line 3 of the night bus'),
        );
        expect(
          colourOf(tester, 'Line 2 of the night bus'),
          OffbeatColors.dark.text3,
        );
        expect(
          colourOf(tester, 'Line 4 of the night bus'),
          OffbeatColors.dark.text2,
        );
        expect(find.text('Translate'), findsNothing);
        expect(
          find.text('Share lines'),
          studio ? findsOneWidget : findsNothing,
        );
      });

      testWidgets('tapping a line plays from it', (tester) async {
        final app = await openLyrics(tester, mode, lyrics: _synced);
        await tester.tap(inSheet('Line 4 of the night bus'));
        await app.settleAll();
        expect(
          app.container.read(playbackPositionProvider).position,
          const Duration(seconds: 20),
        );
        expect(
          colourOf(tester, 'Line 4 of the night bus'),
          accentAt(tester, 'Line 4 of the night bus'),
        );
      });

      testWidgets('the current line slides to the reading position', (
        tester,
      ) async {
        final app = await openLyrics(tester, mode, lyrics: _synced);
        await app.app.handler.seek(const Duration(seconds: 76));
        await app.settleAll();
        // Line 15 (1:15) is current; its top sits 30 % down the sheet's
        // visible list.
        final line = tester.getRect(find.byKey(LyricsView.lineKey(14)));
        final viewport = tester.getRect(
          find
              .descendant(
                of: find.byType(UpNextSheetFrame),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(
          line.top,
          moreOrLessEquals(viewport.top + viewport.height * 0.3, epsilon: 1),
        );
      });

      testWidgets('plain lyrics: the lines in text-1, no current line', (
        tester,
      ) async {
        await openLyrics(
          tester,
          mode,
          lyrics: 'Plain first line\nPlain second line',
        );
        expect(colourOf(tester, 'Plain first line'), OffbeatColors.dark.text1);
        expect(colourOf(tester, 'Plain second line'), OffbeatColors.dark.text1);
      });

      testWidgets('no lyrics: "No lyrics for this song"', (tester) async {
        await openLyrics(tester, mode);
        expect(inSheet('No lyrics for this song'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      for (final size in screenSizes) {
        for (final scale in textScales) {
          testWidgets('lays out at ${size.width.round()} × '
              '${size.height.round()}, text × $scale', (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final app = await openLyrics(
              tester,
              mode,
              lyrics: _synced,
              size: size,
            );
            await app.app.handler.seek(const Duration(seconds: 90));
            await app.settleAll();
            expect(tester.takeException(), isNull);
          });
        }
      }
    });
  }

  testWidgets('studio: "Share lines" opens the lyric share card', (
    tester,
  ) async {
    final app = await openLyrics(tester, AppMode.studio, lyrics: _synced);
    await tester.ensureVisible(find.text('Share lines'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share lines'));
    await app.settleAll();
    expect(app.location(), '/x/home/now-playing/lyrics/share');
  });

  // WI-049: picking lines for the lyric share card (Studio).
  group('picking lines', () {
    Set<int> picked(NowPlayingApp app) =>
        app.container.read(lyricsSelectionProvider);

    /// The `surface-3` box behind line [i], if it is drawn.
    Finder pickedBox(int i) => find.descendant(
      of: find.byKey(LyricsView.lineKey(i)),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color ==
                OffbeatColors.dark.surface3,
      ),
    );

    testWidgets('studio: a long press picks a line; then a tap picks or '
        'unpicks instead of seeking; the button counts them', (tester) async {
      final app = await openLyrics(tester, AppMode.studio, lyrics: _synced);
      await tester.longPress(inSheet('Line 2 of the night bus'));
      await app.settleAll();
      expect(picked(app), {1});
      expect(pickedBox(1), findsOneWidget);
      expect(
        colourOf(tester, 'Line 2 of the night bus'),
        OffbeatColors.dark.text1,
      );
      expect(find.text('Share 1 line'), findsOneWidget);

      await tester.tap(inSheet('Line 4 of the night bus'));
      await app.settleAll();
      expect(picked(app), {1, 3});
      expect(find.text('Share 2 lines'), findsOneWidget);
      // Picking does not seek.
      expect(
        app.container.read(playbackPositionProvider).position,
        Duration.zero,
      );

      await tester.tap(inSheet('Line 2 of the night bus'));
      await app.settleAll();
      expect(picked(app), {3});
      expect(pickedBox(1), findsNothing);

      await tester.longPress(inSheet('Line 4 of the night bus'));
      await app.settleAll();
      expect(picked(app), isEmpty);
      expect(find.text('Share lines'), findsOneWidget);
      // Nothing picked: a tap seeks again.
      await tester.tap(inSheet('Line 4 of the night bus'));
      await app.settleAll();
      expect(
        app.container.read(playbackPositionProvider).position,
        const Duration(seconds: 20),
      );
    });

    testWidgets('studio: plain lines are picked with a tap', (tester) async {
      final app = await openLyrics(
        tester,
        AppMode.studio,
        lyrics: 'Plain first line\nPlain second line',
      );
      await tester.tap(inSheet('Plain second line'));
      await app.settleAll();
      expect(picked(app), {1});
      expect(find.text('Share 1 line'), findsOneWidget);
    });

    testWidgets('studio: at most six lines; a break cannot be picked', (
      tester,
    ) async {
      final app = await openLyrics(tester, AppMode.studio, lyrics: _synced);
      final notifier = app.container.read(lyricsSelectionProvider.notifier);
      // Line 10 (index 9) is an instrumental break.
      expect(notifier.toggle(9), isFalse);
      for (var i = 0; i < LyricsSelection.maxLines; i++) {
        expect(notifier.toggle(i), isTrue);
      }
      expect(notifier.toggle(12), isFalse);
      expect(picked(app), {0, 1, 2, 3, 4, 5});
    });

    testWidgets('studio: the picks are dropped when the song changes', (
      tester,
    ) async {
      final app = await openLyrics(tester, AppMode.studio, lyrics: _synced);
      await tester.longPress(inSheet('Line 2 of the night bus'));
      await app.settleAll();
      expect(picked(app), {1});
      await app.container.read(playerControlsProvider).skipToNext();
      await app.settleAll();
      expect(picked(app), isEmpty);
    });

    testWidgets('studio: a screen reader can pick a line (long-press '
        'action) and hears it is picked', (tester) async {
      final semantics = tester.ensureSemantics();
      final app = await openLyrics(tester, AppMode.studio, lyrics: _synced);
      final line = find.byKey(LyricsView.lineKey(1));
      expect(
        tester.getSemantics(line),
        matchesSemantics(
          label: 'Line 2 of the night bus',
          hint: 'Plays the song from this line',
          isButton: true,
          hasTapAction: true,
          hasLongPressAction: true,
          hasFocusAction: true,
          isFocusable: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: true,
          onLongPressHint: 'Picks this line for a share card',
        ),
      );
      tester.semantics.longPress(
        find.semantics.byPredicate((node) {
          final data = node.getSemanticsData();
          return data.label == 'Line 2 of the night bus' &&
              data.hasAction(SemanticsAction.longPress);
        }),
      );
      await app.settleAll();
      expect(picked(app), {1});
      expect(tester.getSemantics(line).value, 'Picked for sharing');
      semantics.dispose();
    });

    testWidgets('simple: no picking', (tester) async {
      final app = await openLyrics(tester, AppMode.simple, lyrics: _synced);
      await tester.longPress(inSheet('Line 2 of the night bus'));
      await app.settleAll();
      expect(picked(app), isEmpty);
      expect(pickedBox(1), findsNothing);
    });
  });
}
