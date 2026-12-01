// WI-030 session 2: Simple Home (S-10 `A-S10-Home`) in the app, on fakes
// (test/app/startup/fake_startup.dart) with WI-023's seeded library (240
// fictional tracks with plays, likes and playlists). AC1: every section
// renders with the artboard's copy; tiles and cards open the album or "Liked
// songs" route; a track row plays; Settings and "more" open their routes.
// AC2: an empty library shows the S-72 block. Layout at 360 × 640 and
// 430 × 932, text × 1 and × 2.
import 'package:drift/drift.dart' hide Column, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/design/components/music/tile.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_content.dart';
import 'package:offbeat_music/features/home/presentation/simple/simple_home_page.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../../app/routes/support.dart';
import '../../../../app/startup/fake_startup.dart';
import '../../../../design/components/controls/harness.dart';
import '../../../library/data/seeded_library.dart';

const String home = '/s/home';

void main() {
  late FakeStartup app;
  late GoRouter router;

  Map<String, Object> simple({String? theme}) => {
    'settings.firstRunComplete': true,
    'settings.appMode': AppMode.simple.name,
    'settings.themeMode': ?theme,
  };

  /// The app at Simple Home on [library] (the seeded library by default).
  Future<void> launchHome(
    WidgetTester tester, {
    bool seeded = true,
    String? theme,
    DateTime? at,
    Future<void> Function(AppDatabase db)? prepare,
  }) async {
    final db = seeded
        ? await tester.runAsync(() async {
            final db = await openSeededLibrary(closeStreamsSynchronously: true);
            await prepare?.call(db);
            return db;
          })
        : null;
    app = FakeStartup(
      storedSettings: simple(theme: theme),
      database: db,
    )..homeStart = at ?? DateTime(2026, 12, 1, 20);
    final launched = await launchApp(tester, startup: app);
    router = launched.router;
    await tester.pumpAndSettle();
    expect(router.state.uri.path, home);
  }

  String location() => Uri.decodeComponent(router.state.uri.toString());
  String under(ShellScreen screen, [Map<String, String> params = const {}]) =>
      Uri.decodeComponent(screen.locationUnder(home, params));

  void setScreen(WidgetTester tester, Size size, double textScale) {
    tester.view
      ..physicalSize = size * 3
      ..devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Home's vertical scroll view.
  final Finder homeScroll = find.descendant(
    of: find.byType(SimpleHomePage),
    matching: find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ),
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 120, scrollable: homeScroll);
    await tester.pumpAndSettle();
  }

  group('AC1: the seeded library', () {
    testWidgets('greeting, Settings, six tiles, the shelf and the recent '
        'tracks, with the artboard copy', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      await launchHome(tester);

      expect(find.text('Good evening'), findsOneWidget);
      expect(find.bySemanticsLabel('Settings'), findsOneWidget);
      // Jump back in: albums by their last play, "Liked songs" by the
      // last play of a liked track.
      expect(
        [
          for (final tile in tester.widgetList<OffbeatTile>(
            find.byType(OffbeatTile),
          ))
            tile.label,
        ],
        [
          'Night Bus to Nowhere',
          'Écume',
          'Second Summer',
          'Low Tide Radio',
          'Liked songs',
          'Tin Roof Rain',
        ],
      );
      expect(find.text('Recently added'), findsOneWidget);
      expect(find.text('Lantern Field'), findsOneWidget);

      await scrollTo(tester, find.text(seedTrack(0, 0).title));
      expect(find.text('Recently played'), findsOneWidget);
      for (final (album, n) in const [(3, 2), (12, 9), (6, 4), (0, 1)]) {
        expect(find.text(seedTrack(album, n).title), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tile opens its album', (tester) async {
      await launchHome(tester);

      await tester.tap(
        find.widgetWithText(OffbeatTile, 'Night Bus to Nowhere'),
      );
      await tester.pumpAndSettle();

      expect(
        location(),
        under(ShellScreens.album, {'albumId': seedAlbumId(3).value}),
      );
    });

    testWidgets('"Liked songs" opens the Liked songs playlist', (tester) async {
      await launchHome(tester);

      await tester.tap(find.widgetWithText(OffbeatTile, 'Liked songs'));
      await tester.pumpAndSettle();

      expect(location(), '$home/playlist/liked');
    });

    testWidgets('a playlist a play was started from: its tile opens the '
        'playlist (WI-055)', (tester) async {
      late int monday;
      await launchHome(
        tester,
        prepare: (db) async {
          monday = (await (db.select(
            db.playlists,
          )..where((p) => p.name.equals('Monday, gently'))).getSingle()).id;
          await db
              .into(db.playEvents)
              .insert(
                PlayEventsCompanion.insert(
                  trackId: seedTrackId(0, 0).value,
                  playedAt: seedPlaysStart.add(const Duration(minutes: 900)),
                  listenedMs: 60000,
                  sourceKind: const Value('playlist'),
                  sourceId: Value('$monday'),
                ),
              );
        },
      );

      final tile = find.widgetWithText(OffbeatTile, 'Monday, gently');
      expect(tile, findsOneWidget);
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(location(), '$home/playlist/$monday');
    });

    testWidgets('a card on the shelf opens its album', (tester) async {
      await launchHome(tester);

      await tester.tap(find.text('Lantern Field'));
      await tester.pumpAndSettle();

      expect(
        location(),
        under(ShellScreens.album, {'albumId': seedAlbumId(23).value}),
      );
    });

    testWidgets('a track plays the list from it; its row is marked', (
      tester,
    ) async {
      await launchHome(tester);
      final title = seedTrack(6, 4).title;
      await scrollTo(tester, find.text(title));

      await tester.tap(find.text(title));
      // Playing never settles (the dock's sleeve turns): a few frames.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(
        [for (final item in app.handler.queue.value) item.id],
        [
          for (final (album, n) in const [
            (3, 2),
            (12, 9),
            (6, 4),
            (0, 1),
            (0, 0),
          ])
            seedTrackId(album, n).value,
        ],
      );
      expect(app.handler.playbackState.value.queueIndex, 2);
      expect(app.handler.playbackState.value.playing, isTrue);
      expect(location(), home, reason: 'playing stays on Home');
      final row = tester.widget<OffbeatTrackRow>(
        find.widgetWithText(OffbeatTrackRow, title),
      );
      expect(row.current, isTrue);
      expect(row.playing, isTrue);

      // Paused, the player's periodic timers stop before the test ends.
      await app.handler.pause();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester
            .widget<OffbeatTrackRow>(
              find.widgetWithText(OffbeatTrackRow, title),
            )
            .playing,
        isFalse,
      );
    });

    testWidgets('"more" on a row opens Track options', (tester) async {
      await launchHome(tester);
      final title = seedTrack(3, 2).title;
      await scrollTo(tester, find.text(title));

      await tester.tap(find.bySemanticsLabel('More options for $title'));
      await tester.pumpAndSettle();

      expect(
        location(),
        under(ShellScreens.trackOptions, {'trackId': seedTrackId(3, 2).value}),
      );
    });

    testWidgets('Settings opens Settings', (tester) async {
      await launchHome(tester);

      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pumpAndSettle();

      expect(location(), under(ShellScreens.settings));
    });

    testWidgets('the greeting follows the time of day', (tester) async {
      await launchHome(tester, at: DateTime(2026, 12, 1, 11, 59));
      expect(find.text('Good morning'), findsOneWidget);

      await tester.runAsync(
        () => app.homeTimers.elapse(const Duration(minutes: 1)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Good afternoon'), findsOneWidget);
    });

    testWidgets('light theme: Bone background', (tester) async {
      await launchHome(tester, theme: ThemeMode.light.name);

      final page = find.byType(SimpleHomePage);
      expect(
        tester
            .widget<ColoredBox>(
              find
                  .descendant(of: page, matching: find.byType(ColoredBox))
                  .first,
            )
            .color,
        OffbeatColors.light.bg,
      );
    });
  });

  group('AC2: an empty library', () {
    testWidgets('the greeting, then "Nothing here yet" and what to do', (
      tester,
    ) async {
      await launchHome(tester, seeded: false);

      expect(find.text('Good evening'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsOneWidget);
      expect(
        find.text('Songs you save, or copy onto this phone, show up here.'),
        findsOneWidget,
      );
      expect(find.byType(OffbeatTile), findsNothing);
      expect(find.text('Recently added'), findsNothing);
    });

    testWidgets('"Find something to play" opens Search', (tester) async {
      await launchHome(tester, seeded: false);

      await tester.tap(find.text('Find something to play'));
      await tester.pumpAndSettle();

      expect(location(), AppRoutes.tab(AppMode.simple, ShellTab.search));
    });

    testWidgets('"Scan this phone" opens Music access', (tester) async {
      await launchHome(tester, seeded: false);

      await tester.tap(find.text('Scan this phone'));
      await tester.pumpAndSettle();

      expect(location(), AppRoutes.musicAccess);
    });
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        final name =
            '${size.width.toInt()} × ${size.height.toInt()}, text ×$scale';

        testWidgets('fits at $name, down to the last row', (tester) async {
          setScreen(tester, size, scale);
          await launchHome(tester);
          expect(tester.takeException(), isNull);

          await scrollTo(tester, find.text(seedTrack(0, 0).title));
          expect(tester.takeException(), isNull);
          // The last row ends above the dock.
          final last = tester.getRect(
            find.widgetWithText(OffbeatTrackRow, seedTrack(0, 0).title),
          );
          await tester.drag(homeScroll, const Offset(0, -2000));
          await tester.pumpAndSettle();
          final settled = tester.getRect(
            find.widgetWithText(OffbeatTrackRow, seedTrack(0, 0).title),
          );
          expect(settled.bottom, lessThanOrEqualTo(last.bottom));
          expect(
            size.height - settled.bottom,
            greaterThanOrEqualTo(120 - 1),
            reason: 'clears the dock as on the artboard',
          );
        });

        testWidgets('empty library fits at $name', (tester) async {
          setScreen(tester, size, scale);
          await launchHome(tester, seeded: false);

          expect(tester.takeException(), isNull);
          await scrollTo(tester, find.text('Scan this phone'));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the view on its own', () {
    Future<void> pumpView(
      WidgetTester tester, {
      HomeContent? content,
      bool failed = false,
      VoidCallback? onRetry,
    }) => pumpControl(
      tester,
      SimpleHomeView(
        greeting: HomeGreeting.afternoon,
        content: content,
        failed: failed,
        artworkOf: (_, {large = false}) => null,
        onSettings: () {},
        onOpenAlbum: (_) {},
        onOpenLikedSongs: () {},
        onPlayTrack: (_) {},
        onTrackOptions: (_) {},
        onFindMusic: () {},
        onScan: () {},
        onRetry: onRetry ?? () {},
      ),
      theme: OffbeatTheme.dark,
    );

    testWidgets('while Home first loads: the greeting alone', (tester) async {
      await pumpView(tester);

      expect(find.text('Good afternoon'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsNothing);
      expect(find.byType(OffbeatTile), findsNothing);
    });

    testWidgets('Home could not be read: the error block and "Try again"', (
      tester,
    ) async {
      var retried = 0;
      await pumpView(tester, failed: true, onRetry: () => retried++);

      expect(find.text('Something went wrong'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(retried, 1);
    });
  });
}
