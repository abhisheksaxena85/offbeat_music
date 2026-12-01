// Simple's Now Playing (A-S30, WI-036 session 2) in the app on fakes: the
// "Up next" line, close, swipe down, the links, nothing playing, and the
// layout at two sizes × two text scales.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/placeholder_pages.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/artist_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/simple/simple_now_playing_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../../design/components/controls/harness.dart';
import '../../../library/data/seeded_library.dart';
import '../now_playing_app.dart';
import '../now_playing_support.dart';

void main() {
  Future<NowPlayingApp> openApp(
    WidgetTester tester, {
    List<(int, int)> queue = const [(0, 0), (1, 0), (2, 0)],
  }) async {
    useScreen(tester, artboardPhone);
    final app = await NowPlayingApp.launch(
      tester,
      AppMode.simple,
      queue: queue,
    );
    await app.open();
    return app;
  }

  testWidgets('Simple shows its layout with the "Up next" line under the '
      'transport', (tester) async {
    await openApp(tester);
    expect(find.byType(SimpleNowPlayingView), findsOneWidget);
    final next = seedTrack(0, 0 + 0);
    expect(find.text(next.title), findsOneWidget);
    final upNext = seedTrack(1, 0);
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('${upNext.title}, ${upNext.artist}'), findsOneWidget);

    final line = tester.getRect(find.byType(SimpleUpNextLine));
    final transport = tester.getRect(find.byType(NowPlayingTransport));
    expect(line.top, transport.bottom + 24);
    expect(line.left, 20);
    expect(line.width, 350);
    expect(line.height, 56);
    expect(find.bySemanticsLabel('Show up next and lyrics'), findsOneWidget);
  });

  testWidgets('the "Up next" line opens Up Next above Now Playing', (
    tester,
  ) async {
    final app = await openApp(tester);
    await tester.tap(find.byType(SimpleUpNextLine));
    await app.settleAll();
    expect(app.location(), '/s/home/now-playing/up-next');
    expect(
      find.byWidgetPredicate(
        (w) => w is RoutePlaceholderPage && w.screen == 'S-32 Up Next',
      ),
      findsOneWidget,
    );
  });

  testWidgets('no "Up next" line on the last track (repeat off)', (
    tester,
  ) async {
    await openApp(tester, queue: const [(0, 0)]);
    expect(find.byType(SimpleUpNextLine), findsNothing);
    expect(find.byType(NowPlayingTransport), findsOneWidget);
  });

  testWidgets('close returns to where it was opened', (tester) async {
    final app = await openApp(tester);
    await tester.tap(find.bySemanticsLabel('Close player'));
    await app.settleAll();
    expect(app.location(), '/s/home');
    expect(find.byType(NowPlayingPage), findsNothing);
  });

  testWidgets('swipe down closes; a short pull springs back', (tester) async {
    final app = await openApp(tester);
    final before = tester.getTopLeft(find.byType(NowPlayingTitleBlock)).dy;
    await tester.drag(find.byType(NowPlayingTitleBlock), const Offset(0, 40));
    await app.settleAll();
    expect(app.location(), '/s/home/now-playing');
    expect(
      tester.getTopLeft(find.byType(NowPlayingTitleBlock)).dy,
      before,
      reason: 'back in place',
    );

    await tester.drag(find.byType(NowPlayingTitleBlock), const Offset(0, 200));
    await app.settleAll();
    expect(app.location(), '/s/home');
  });

  testWidgets('a fast short fling down closes too', (tester) async {
    final app = await openApp(tester);
    await tester.fling(
      find.byType(NowPlayingTitleBlock),
      const Offset(0, 60),
      1500,
    );
    await app.settleAll();
    expect(app.location(), '/s/home');
  });

  testWidgets('the album and the artist open below the tab (the player '
      'closes); More options opens the song\'s options', (tester) async {
    final track = seedTrack(0, 0);
    var app = await openApp(tester);
    await tester.tap(find.text(track.album));
    await app.settleAll();
    expect(app.location(), '/s/home/album/${track.albumId.value}');
    expect(find.byType(AlbumPage), findsOneWidget);
    expect(find.byType(NowPlayingPage), findsNothing);

    await app.open();
    await tester.tap(
      find
          .descendant(
            of: find.byType(NowPlayingTitleBlock),
            matching: find.text(track.artist),
          )
          .last,
    );
    await app.settleAll();
    expect(app.location(), '/s/home/artist/${track.artistId.value}');
    expect(find.byType(ArtistPage), findsOneWidget);

    app = app;
    await app.open();
    await tester.tap(find.bySemanticsLabel('More options'));
    await app.settleAll();
    expect(app.location(), '/s/home/now-playing/track/${track.id.value}');
  });

  testWidgets('nothing queued: "Nothing playing" and a way back', (
    tester,
  ) async {
    final app = await openApp(tester, queue: const []);
    expect(find.text('Nothing playing'), findsOneWidget);
    expect(
      find.text('Play a song from your library and it shows here.'),
      findsOneWidget,
    );
    expect(find.byType(NowPlayingTransport), findsNothing);
    await tester.tap(find.bySemanticsLabel('Close player'));
    await app.settleAll();
    expect(app.location(), '/s/home');
  });

  for (final size in screenSizes) {
    for (final scale in textScales) {
      testWidgets('lays out at ${size.width.round()} × '
          '${size.height.round()}, text × $scale, and scrolls to the '
          '"Up next" line', (tester) async {
        useScreen(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final app = await NowPlayingApp.launch(tester, AppMode.simple);
        await app.open();
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byType(SimpleUpNextLine),
          100,
          scrollable: find
              .descendant(
                of: find.byType(NowPlayingSkeleton),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.byType(SimpleUpNextLine).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
