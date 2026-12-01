// WI-038 (owner decision 2026-12-02, option B): a swipe up on Now Playing
// opens the Up Next | Lyrics sheet in both modes (`screen-inventory.md`:
// "swipe up: Up Next | Lyrics"), so Simple reaches the queue and lyrics
// also when nothing plays next. It must not fight swipe down to close or
// the seek bar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/seek_bar.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_page.dart';
import 'package:offbeat_music/features/player/presentation/simple/simple_now_playing_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../now_playing_app.dart';
import '../now_playing_support.dart';

void main() {
  Future<NowPlayingApp> openApp(
    WidgetTester tester,
    AppMode mode, {
    List<(int, int)> queue = const [(0, 0), (1, 0), (2, 0)],
  }) async {
    useScreen(tester, artboardPhone);
    final app = await NowPlayingApp.launch(tester, mode, queue: queue);
    await app.open();
    return app;
  }

  for (final mode in AppMode.values) {
    final player = mode == AppMode.simple
        ? '/s/home/now-playing'
        : '/x/home/now-playing';

    testWidgets('${mode.name}: a swipe up opens Up Next; a short push '
        'stays', (tester) async {
      final app = await openApp(tester, mode);
      await tester.drag(
        find.byType(NowPlayingTitleBlock),
        const Offset(0, -30),
      );
      await app.settleAll();
      expect(app.location(), player, reason: 'too short');
      expect(find.byType(UpNextSheet), findsNothing);

      await tester.drag(
        find.byType(NowPlayingTitleBlock),
        const Offset(0, -200),
      );
      await app.settleAll();
      expect(app.location(), '$player/up-next');
      expect(find.byType(UpNextSheet), findsOneWidget);
    });

    testWidgets('${mode.name}: a fast short fling up opens it too', (
      tester,
    ) async {
      final app = await openApp(tester, mode);
      await tester.fling(
        find.byType(NowPlayingTitleBlock),
        const Offset(0, -60),
        1500,
      );
      await app.settleAll();
      expect(app.location(), '$player/up-next');
    });

    testWidgets('${mode.name}: swipe down still closes, and does not open '
        'Up Next', (tester) async {
      final app = await openApp(tester, mode);
      await tester.drag(
        find.byType(NowPlayingTitleBlock),
        const Offset(0, 200),
      );
      await app.settleAll();
      expect(app.location(), player.replaceAll('/now-playing', ''));
      expect(find.byType(NowPlayingPage), findsNothing);
      expect(find.byType(UpNextSheet), findsNothing);
    });

    testWidgets('${mode.name}: dragging along the seek bar seeks and opens '
        'nothing; a vertical drag on it is a swipe', (tester) async {
      final app = await openApp(tester, mode);
      final bar = find.byType(OffbeatSeekBar);
      final rect = tester.getRect(bar);
      await tester.dragFrom(
        Offset(rect.left + 10, rect.center.dy),
        Offset(rect.width * 0.5, -6),
      );
      await app.settleAll();
      expect(app.location(), player);
      expect(find.byType(UpNextSheet), findsNothing);
      final position = app.app.handler.playbackState.value.updatePosition;
      expect(position, greaterThan(Duration.zero), reason: 'it sought');

      await tester.dragFrom(rect.center, const Offset(0, -200));
      await app.settleAll();
      expect(app.location(), '$player/up-next');
    });
  }

  testWidgets('Simple reaches Up Next and Lyrics by swiping up when nothing '
      'plays next (no "Up next" line)', (tester) async {
    final app = await openApp(tester, AppMode.simple, queue: const [(0, 0)]);
    expect(find.byType(SimpleUpNextLine), findsNothing);
    await tester.drag(find.byType(NowPlayingTitleBlock), const Offset(0, -200));
    await app.settleAll();
    expect(app.location(), '/s/home/now-playing/up-next');
    await tester.tap(find.text('Lyrics'));
    await app.settleAll();
    expect(find.byType(UpNextSheet), findsOneWidget);
  });

  testWidgets('a short phone: the screen scrolls first, then the swipe up '
      'at the bottom opens Up Next', (tester) async {
    useScreen(tester, const Size(360, 640));
    final app = await NowPlayingApp.launch(tester, AppMode.studio);
    await app.open();
    await tester.drag(find.byType(NowPlayingTransport), const Offset(0, -40));
    await app.settleAll();
    expect(app.location(), '/x/home/now-playing', reason: 'scrolled');
    await tester.drag(find.byType(NowPlayingTransport), const Offset(0, -400));
    await app.settleAll();
    expect(app.location(), '/x/home/now-playing/up-next');
  });
}
