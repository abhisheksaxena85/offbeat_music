// Up Next (S-32, WI-037 session 1) in the app on fakes, both modes: the
// sheet over Now Playing (tabs, shuffle, repeat, sleep timer), the
// now-playing row and the rows to come, play a row, reorder with ticks,
// swipe to remove; Studio's Save queue, saved queues and Clear; "Playing
// from" naming the queue's source; layout at two sizes × two text scales.
// Fictional tracks.
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/player/data/playback_providers.dart';
import 'package:offbeat_music/features/player/domain/repeat_mode.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_parts.dart';
import 'package:offbeat_music/features/player/presentation/simple/simple_up_next_view.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_up_next_view.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../design/components/controls/harness.dart';
import '../../library/data/seeded_library.dart';
import 'now_playing_app.dart';
import 'now_playing_support.dart';

const _queue = [(0, 0), (0, 1), (0, 2), (0, 3)];

String _title(int album, int n) => seedTrack(album, n).title;

void main() {
  /// The haptics asked for, by type.
  late List<String> haptics;

  setUp(() => haptics = []);

  Future<NowPlayingApp> openSheet(
    WidgetTester tester,
    AppMode mode, {
    List<(int, int)> queue = _queue,
    Size size = artboardPhone,
  }) async {
    useScreen(tester, size);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final app = await NowPlayingApp.launch(tester, mode, queue: queue);
    await app.open();
    app.router.go('${app.nowPlaying}/up-next');
    await app.settleAll();
    expect(find.byType(UpNextSheet), findsOneWidget);
    return app;
  }

  List<String> queuedTitles(NowPlayingApp app) => [
    for (final e in app.container.read(upNextProvider)) e.item.title,
  ];

  Finder rowOf(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(OffbeatTrackRow),
  );

  int ticks() =>
      haptics.where((h) => h == 'HapticFeedbackType.selectionClick').length;

  for (final mode in AppMode.values) {
    final simple = mode == AppMode.simple;
    group(mode.name, () {
      testWidgets('the sheet: tabs, toggles, "Now playing" and "Next up" in '
          'play order; its top 118 below the screen\'s', (tester) async {
        await openSheet(tester, mode);
        expect(
          find.byType(simple ? SimpleUpNextView : StudioUpNextView),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(UpNextTabButton),
            matching: find.text('Up next'),
          ),
          findsOneWidget,
        );
        expect(find.text('Lyrics'), findsOneWidget);
        expect(find.bySemanticsLabel('Sleep timer'), findsOneWidget);
        expect(find.text('Now playing'), findsOneWidget);
        expect(find.text('Next up'), findsOneWidget);
        expect(find.byType(UpNextNowPlayingRow), findsOneWidget);
        final current = find.descendant(
          of: find.byType(UpNextNowPlayingRow),
          matching: find.text(_title(0, 0)),
        );
        expect(current, findsOneWidget);
        for (final n in [1, 2, 3]) {
          expect(rowOf(_title(0, n)), findsOneWidget);
        }
        expect(
          tester.getTopLeft(rowOf(_title(0, 1))).dy,
          lessThan(tester.getTopLeft(rowOf(_title(0, 2))).dy),
        );
        expect(tester.getSize(rowOf(_title(0, 1))).height, 60);

        final sheet = tester.getRect(find.byType(UpNextSheetFrame));
        expect(sheet.top, 118);
        expect(sheet.bottom, artboardPhone.height);
        expect(find.text('Save queue'), simple ? findsNothing : findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('tapping a row plays it; the list follows', (tester) async {
        final app = await openSheet(tester, mode);
        await tester.tap(rowOf(_title(0, 2)));
        await app.settleAll();
        expect(app.container.read(currentTrackProvider)!.title, _title(0, 2));
        expect(queuedTitles(app), [_title(0, 3)]);
        expect(rowOf(_title(0, 3)), findsOneWidget);
      });

      testWidgets('dragging a row by its grip moves it, with a tick when '
          'picked up, at each row it passes and when dropped', (tester) async {
        final app = await openSheet(tester, mode);
        final row = tester.getRect(rowOf(_title(0, 1)));
        final grip = Offset(row.right - 10 - 24, row.center.dy);
        final gesture = await tester.startGesture(grip);
        await tester.pump(const Duration(milliseconds: 50));
        for (var i = 0; i < 12; i++) {
          await gesture.moveBy(const Offset(0, 10));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await app.settleAll();

        expect(queuedTitles(app), [_title(0, 2), _title(0, 3), _title(0, 1)]);
        // Picked up, passed two rows, dropped.
        expect(ticks(), 4);
        expect(
          tester.getTopLeft(rowOf(_title(0, 1))).dy,
          greaterThan(tester.getTopLeft(rowOf(_title(0, 3))).dy),
        );
      });

      testWidgets('swiping a row toward the start removes it from the queue', (
        tester,
      ) async {
        final app = await openSheet(tester, mode);
        await tester.fling(rowOf(_title(0, 2)), const Offset(-300, 0), 1000);
        await app.settleAll();
        expect(queuedTitles(app), [_title(0, 1), _title(0, 3)]);
        expect(rowOf(_title(0, 2)), findsNothing);
        expect(app.container.read(currentTrackProvider)!.title, _title(0, 0));
      });

      testWidgets('screen readers can move and remove rows', (tester) async {
        final semantics = tester.ensureSemantics();
        final app = await openSheet(tester, mode);
        var node = tester.getSemantics(find.text(_title(0, 1)));
        while ((node.getSemanticsData().customSemanticsActionIds ?? [])
            .isEmpty) {
          node = node.parent!;
        }
        final actions = node.getSemanticsData().customSemanticsActionIds!;
        final labels = [
          for (final id in actions) CustomSemanticsAction.getAction(id)!.label,
        ];
        // The first row: nothing above it.
        expect(labels, ['Move down', 'Remove from queue']);
        node.owner!.performAction(
          node.id,
          SemanticsAction.customAction,
          actions.first,
        );
        await app.settleAll();
        expect(queuedTitles(app), [_title(0, 2), _title(0, 1), _title(0, 3)]);
        semantics.dispose();
      });

      testWidgets('shuffle and repeat in the header; repeat one shows its '
          '"1"', (tester) async {
        final app = await openSheet(tester, mode);
        final header = find.byType(UpNextHeader);
        await tester.tap(
          find.descendant(
            of: header,
            matching: find.bySemanticsLabel('Shuffle'),
          ),
        );
        await app.settleAll();
        expect(app.container.read(shuffleEnabledProvider), isTrue);
        final repeat = find.descendant(
          of: header,
          matching: find.byType(NowPlayingRepeatButton),
        );
        await tester.tap(repeat);
        await app.settleAll();
        await tester.tap(repeat);
        await app.settleAll();
        expect(app.container.read(repeatModeProvider), RepeatMode.one);
        expect(
          find.descendant(
            of: header,
            matching: find.byKey(NowPlayingRepeatButton.repeatOneKey),
          ),
          findsOneWidget,
        );
      });

      testWidgets('tabs switch in the sheet with a tick; the sleep timer '
          'opens above Now Playing', (tester) async {
        final app = await openSheet(tester, mode);
        await tester.tap(find.text('Lyrics'));
        await app.settleAll();
        expect(ticks(), 1);
        expect(find.text('Next up'), findsNothing);
        await tester.tap(find.text('Up next').last);
        await app.settleAll();
        expect(find.text('Next up'), findsOneWidget);
        expect(ticks(), 2);

        await tester.tap(find.bySemanticsLabel('Sleep timer'));
        await app.settleAll();
        expect(app.location(), '${app.nowPlaying}/sleep-timer');
      });

      testWidgets('the lyrics link opens the sheet on the Lyrics tab', (
        tester,
      ) async {
        final app = await openSheet(tester, mode);
        app.router.go('${app.nowPlaying}/lyrics');
        await app.settleAll();
        expect(find.byType(UpNextSheet), findsOneWidget);
        expect(find.text('Next up'), findsNothing);
      });

      testWidgets('on the last track: "Nothing plays after this song"', (
        tester,
      ) async {
        await openSheet(tester, mode, queue: const [(0, 0)]);
        expect(find.text('Nothing plays after this song'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('"Playing from" names the playlist the queue started from '
          'and opens it', (tester) async {
        final app = await openSheet(tester, mode);
        final playlist = (await tester.runAsync(
          () => app.container
              .read(playlistRepositoryProvider)
              .create(name: 'Night walks'),
        ))!;
        await app.app.handler.setQueue([
          for (final (album, n) in _queue) seedItem(album, n),
        ], source: PlaylistPlaySource(playlist.id));
        app.router.pop();
        await app.settleAll();
        expect(find.text('Playing from'), findsOneWidget);
        expect(find.text('Night walks'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Playing from Night walks. Open playlist'),
          findsOneWidget,
        );
        await tester.tap(find.text('Night walks'));
        await app.settleAll();
        expect(
          app.location(),
          '${simple ? '/s' : '/x'}/home/playlist/${playlist.id}',
        );
      });

      for (final size in screenSizes) {
        for (final scale in textScales) {
          testWidgets('lays out at ${size.width.round()} × '
              '${size.height.round()}, text × $scale', (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await openSheet(tester, mode, size: size);
            expect(tester.takeException(), isNull);
            final scrollable = find
                .descendant(
                  of: find.byType(UpNextSheetFrame),
                  matching: find.byType(Scrollable),
                )
                .first;
            await tester.scrollUntilVisible(
              rowOf(_title(0, 3)),
              100,
              scrollable: scrollable,
            );
            if (!simple) {
              await tester.scrollUntilVisible(
                find.text('Clear'),
                100,
                scrollable: scrollable,
              );
            }
            expect(tester.takeException(), isNull);
          });
        }
      }
    });
  }

  group('studio', () {
    testWidgets('Clear leaves only the song that plays', (tester) async {
      final app = await openSheet(tester, AppMode.studio);
      await tester.tap(find.text('Clear'));
      await app.settleAll();
      expect(queuedTitles(app), isEmpty);
      expect(find.text('Nothing plays after this song'), findsOneWidget);
      expect(app.container.read(currentTrackProvider)!.title, _title(0, 0));
    });

    testWidgets('Save queue names it; a saved queue plays again by a tap; '
        'deleting it offers Undo', (tester) async {
      final app = await openSheet(tester, AppMode.studio);
      await tester.tap(find.text('Save queue'));
      await app.settleAll();
      expect(find.byType(StudioSaveQueueSheet), findsOneWidget);
      expect(find.text('Queue name'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '  Evening  ');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await app.settleAll();
      expect(find.byType(StudioSaveQueueSheet), findsNothing);

      final saved = find.text('Evening');
      await tester.scrollUntilVisible(
        saved,
        100,
        scrollable: find
            .descendant(
              of: find.byType(UpNextSheetFrame),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Saved queues'), findsOneWidget);
      expect(find.text('4 songs'), findsOneWidget);

      // Something else plays; the saved queue comes back from its first.
      await app.app.handler.setQueue([seedItem(5, 0), seedItem(5, 1)]);
      await app.settleAll();
      await tester.tap(saved);
      // It plays: pause it so the moving bars let the frames settle.
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await app.app.handler.pause();
      await app.settleAll();
      expect(app.container.read(playbackStatusProvider).playing, isFalse);
      expect(app.container.read(currentTrackProvider)!.title, _title(0, 0));
      expect(queuedTitles(app), [_title(0, 1), _title(0, 2), _title(0, 3)]);

      await tester.tap(find.bySemanticsLabel('Delete Evening'));
      await app.settleAll();
      expect(find.text('Evening'), findsNothing);
      expect(find.text('Deleted Evening'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await app.settleAll();
      expect(find.text('Evening'), findsOneWidget);
    });
  });
}
