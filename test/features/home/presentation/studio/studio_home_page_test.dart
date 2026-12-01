// WI-031 session 2: Studio Home (S-10 `B-S10-Home`) in the app, on fakes
// (test/app/startup/fake_startup.dart) with WI-023's seeded library (240
// fictional tracks in Indie, Jazz, Ambient and Folk with plays in June
// 2026, likes and playlists). AC2: every section renders with the
// artboard's copy and real data (mood chips, four tiles, daily mixes, "New
// for you", the stats teaser, "Recently played"); every tap opens its
// route or plays; a library under 30 tracks hides the mixes; an empty
// library shows the S-72 block. Layout at 360 × 640 and 430 × 932, text ×1
// and ×2.
import 'dart:async';

import 'package:drift/drift.dart' hide Column, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/controls/chips.dart';
import 'package:offbeat_music/design/components/music/card.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/design/components/music/tile.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_content.dart';
import 'package:offbeat_music/features/home/presentation/studio/studio_home_page.dart';
import 'package:offbeat_music/features/library/domain/library_listings.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../../../app/routes/support.dart';
import '../../../../app/startup/fake_startup.dart';
import '../../../../design/components/controls/harness.dart';
import '../../../library/data/seeded_library.dart';

const String home = '/x/home';

void main() {
  late FakeStartup app;
  late GoRouter router;

  Map<String, Object> studio({String? theme}) => {
    'settings.firstRunComplete': true,
    'settings.appMode': AppMode.studio.name,
    'settings.themeMode': ?theme,
  };

  /// The app at Studio Home on the seeded library (or an empty one).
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
      storedSettings: studio(theme: theme),
      database: db,
    )..homeStart = at ?? DateTime(2026, 12, 1, 20); // a Tuesday evening
    final launched = await launchApp(tester, startup: app);
    router = launched.router;
    await tester.pumpAndSettle();
    expect(router.state.uri.path, home);
  }

  AppDatabase database() => app.database;

  /// Runs [change] on the database, then lets Home follow. Runs in the
  /// test's zone and pumps until done: drift serialises queries, and one
  /// Home started in the test's zone would hold up a write run outside it.
  Future<void> change(
    WidgetTester tester,
    Future<void> Function(AppDatabase db) change,
  ) async {
    var done = false;
    Object? error;
    unawaited(
      change(database()).then<void>(
        (_) => done = true,
        onError: (Object e) {
          error = e;
          done = true;
        },
      ),
    );
    for (var i = 0; i < 100 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(done, isTrue, reason: 'the database change did not finish');
    if (error != null) throw error!;
    await tester.pumpAndSettle();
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

  /// The History button at the top (the heading link has the same name).
  final Finder historyButton = find.byWidgetPredicate(
    (w) => w is OffbeatIconButton && w.semanticLabel == 'History',
  );

  /// Home's vertical scroll view.
  final Finder homeScroll = find.descendant(
    of: find.byType(StudioHomePage),
    matching: find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ),
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 120, scrollable: homeScroll);
    await tester.pumpAndSettle();
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await scrollTo(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  List<String> cardTitles(WidgetTester tester, String shelf) => [
    for (final card in tester.widgetList<OffbeatCard>(
      find.descendant(
        of: find.ancestor(
          of: find.text(shelf),
          matching: find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == 'OffbeatShelf',
          ),
        ),
        matching: find.byType(OffbeatCard),
      ),
    ))
      card.title,
  ];

  group('AC2: the seeded library', () {
    testWidgets('greeting, History and Settings, the mood chips, four '
        'tiles', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      await launchHome(tester);

      expect(find.text('Good evening'), findsOneWidget);
      expect(historyButton, findsOneWidget);
      expect(find.bySemanticsLabel('Settings'), findsOneWidget);
      // "For you" selected, then the moods the seed's genres fit: Ambient
      // → Focus; Jazz, Folk → Unwind; Indie → Commute; nothing for Energy.
      final chips = tester.widgetList<OffbeatChip>(find.byType(OffbeatChip));
      expect(
        [for (final chip in chips) chip.label],
        ['For you', 'Focus', 'Unwind', 'Commute'],
      );
      expect(
        [for (final chip in chips) chip.selected],
        [true, null, null, null],
      );
      // Jump back in: the first four of Simple's six.
      expect(
        [
          for (final tile in tester.widgetList<OffbeatTile>(
            find.byType(OffbeatTile),
          ))
            tile.label,
        ],
        ['Night Bus to Nowhere', 'Écume', 'Second Summer', 'Low Tide Radio'],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('daily mixes: genre mixes by plays, then library mixes, with '
        'their artists', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      await launchHome(tester);
      await scrollTo(tester, find.text('Daily mixes'));

      expect(cardTitles(tester, 'Daily mixes'), [
        'Indie mix',
        'Ambient mix',
        'Folk mix',
        'Jazz mix',
        'Daily mix 1',
        'Daily mix 2',
      ]);
      final first = tester.widget<OffbeatCard>(
        find.widgetWithText(OffbeatCard, 'Indie mix'),
      );
      expect(first.size, 132);
      expect(first.subtitle, endsWith(' and more'));
    });

    testWidgets('"New for you": the albums added last, with their artist', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      await launchHome(tester);
      await scrollTo(tester, find.text('New for you'));

      final titles = cardTitles(tester, 'New for you');
      expect(titles.take(3), ['Lantern Field', 'Demos', 'Chai at Midnight']);
      expect(
        tester
            .widget<OffbeatCard>(
              find.widgetWithText(OffbeatCard, 'Lantern Field'),
            )
            .subtitle,
        seedArtists[7],
      );
      expect(find.text('See all'), findsOneWidget);
    });

    testWidgets('the stats teaser: nothing yet this week, then this week\'s '
        'time and top artist', (tester) async {
      await launchHome(tester);
      await scrollTo(tester, find.text('0 min this week'));
      expect(find.text('See your listening stats'), findsOneWidget);

      // Plays today (Tuesday): 2 hr 1 min, most of it Juno Varela.
      await change(tester, (db) async {
        for (final (album, ms) in const [(3, 7200000), (0, 60000)]) {
          await db
              .into(db.playEvents)
              .insert(
                PlayEventsCompanion.insert(
                  trackId: seedTrackId(album, 0).value,
                  playedAt: DateTime(2026, 12, 1, 19),
                  listenedMs: ms,
                ),
              );
        }
      });

      expect(find.text('2 hr 1 min this week'), findsOneWidget);
      expect(
        find.text('Mostly ${seedArtists[1]}. See your listening stats'),
        findsOneWidget,
      );
    });

    testWidgets('"Recently played" with lengths and "History"', (tester) async {
      await launchHome(tester);
      await scrollTo(tester, find.text(seedTrack(0, 0).title));

      expect(find.text('Recently played'), findsOneWidget);
      final rows = tester.widgetList<OffbeatTrackRow>(
        find.byType(OffbeatTrackRow),
      );
      expect(rows, hasLength(5));
      for (final row in rows) {
        expect(row.trailing, OffbeatTrackTrailing.both);
        expect(row.density, OffbeatRowDensity.studio);
      }
    });

    testWidgets('light theme: Bone background', (tester) async {
      await launchHome(tester, theme: ThemeMode.light.name);

      expect(
        tester
            .widget<ColoredBox>(
              find
                  .descendant(
                    of: find.byType(StudioHomePage),
                    matching: find.byType(ColoredBox),
                  )
                  .first,
            )
            .color,
        OffbeatColors.light.bg,
      );
    });
  });

  group('AC2: what each part opens', () {
    testWidgets('History and Settings', (tester) async {
      await launchHome(tester);

      await tester.tap(historyButton);
      await tester.pumpAndSettle();
      expect(location(), under(ShellScreens.history));

      router.go(home);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pumpAndSettle();
      expect(location(), under(ShellScreens.settings));
    });

    testWidgets('a mood chip opens its genres', (tester) async {
      await launchHome(tester);

      await tester.tap(find.widgetWithText(OffbeatChip, 'Focus'));
      await tester.pumpAndSettle();

      expect(location(), under(ShellScreens.genre, {'genre': 'mood:focus'}));
    });

    testWidgets('"For you" stays on Home', (tester) async {
      await launchHome(tester);

      await tester.tap(find.widgetWithText(OffbeatChip, 'For you'));
      await tester.pumpAndSettle();

      expect(location(), home);
    });

    testWidgets('a tile opens its album', (tester) async {
      await launchHome(tester);

      await tester.tap(find.widgetWithText(OffbeatTile, 'Écume'));
      await tester.pumpAndSettle();

      expect(
        location(),
        under(ShellScreens.album, {'albumId': seedAlbumId(12).value}),
      );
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

    testWidgets('a mix opens it as a playlist', (tester) async {
      await launchHome(tester);

      await tapAndSettle(tester, find.widgetWithText(OffbeatCard, 'Indie mix'));

      expect(
        location(),
        under(ShellScreens.playlist, {'playlistId': 'mix:genre:indie'}),
      );
    });

    testWidgets('a new album opens it; "See all" opens the Library', (
      tester,
    ) async {
      await launchHome(tester);

      await tapAndSettle(
        tester,
        find.widgetWithText(OffbeatCard, 'Lantern Field'),
      );
      expect(
        location(),
        under(ShellScreens.album, {'albumId': seedAlbumId(23).value}),
      );

      router.go(home);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('See all'));
      expect(location(), AppRoutes.tab(AppMode.studio, ShellTab.library));
    });

    testWidgets('the stats teaser opens Listening stats', (tester) async {
      await launchHome(tester);

      await tapAndSettle(tester, find.text('0 min this week'));

      expect(location(), under(ShellScreens.listeningStats));
    });

    testWidgets('"History" next to Recently played opens History', (
      tester,
    ) async {
      await launchHome(tester);
      await scrollTo(tester, find.text(seedTrack(0, 0).title));

      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Recently played'),
            matching: find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == 'OffbeatSectionHeader',
            ),
          ),
          matching: find.text('History'),
        ),
      );
      await tester.pumpAndSettle();

      expect(location(), under(ShellScreens.history));
    });

    testWidgets('a track plays the list from it; "more" opens Track options', (
      tester,
    ) async {
      await launchHome(tester);
      final title = seedTrack(12, 9).title;
      await scrollTo(tester, find.text(seedTrack(0, 0).title));

      await tester.tap(find.text(title));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(app.handler.playbackState.value.queueIndex, 1);
      expect(app.handler.queue.value, hasLength(5));
      expect(
        tester
            .widget<OffbeatTrackRow>(
              find.widgetWithText(OffbeatTrackRow, title),
            )
            .current,
        isTrue,
      );
      await app.handler.pause();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.bySemanticsLabel('More options for $title'));
      await tester.pumpAndSettle();
      expect(
        location(),
        under(ShellScreens.trackOptions, {'trackId': seedTrackId(12, 9).value}),
      );
    });
  });

  group('AC1 in the app: small libraries and missing genres', () {
    testWidgets('under 30 tracks: no "Daily mixes"', (tester) async {
      await launchHome(tester);
      expect(find.text('Daily mixes', skipOffstage: false), findsOneWidget);

      // Keep 29 tracks (ms:1001 to ms:1029).
      await change(
        tester,
        (db) => (db.delete(
          db.tracks,
        )..where((t) => t.id.isBiggerOrEqualValue('ms:1030'))).go(),
      );

      expect(find.text('Daily mixes', skipOffstage: false), findsNothing);
      expect(find.text('New for you', skipOffstage: false), findsOneWidget);
    });

    testWidgets('no genre a mood fits: no chip row', (tester) async {
      await launchHome(tester);
      expect(find.byType(OffbeatChip), findsNWidgets(4));

      await change(tester, (db) => db.delete(db.genres).go());

      expect(find.byType(OffbeatChip), findsNothing);
      expect(find.byType(OffbeatTile), findsNWidgets(4));
    });
  });

  group('AC2: an empty library', () {
    testWidgets('the greeting, then "Nothing here yet" and what to do', (
      tester,
    ) async {
      await launchHome(tester, seeded: false);

      expect(find.text('Good evening'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsOneWidget);
      expect(find.byType(OffbeatChip), findsNothing);
      expect(find.text('Daily mixes'), findsNothing);
      expect(find.text('New for you'), findsNothing);

      await tester.tap(find.text('Find something to play'));
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.tab(AppMode.studio, ShellTab.search));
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
          await tester.drag(homeScroll, const Offset(0, -4000));
          await tester.pumpAndSettle();
          final last = tester.getRect(
            find.widgetWithText(OffbeatTrackRow, seedTrack(0, 0).title),
          );
          expect(
            size.height - last.bottom,
            greaterThanOrEqualTo(172 - 1),
            reason: 'clears the dock as on the artboard',
          );
          expect(tester.takeException(), isNull);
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
    final l10n = AppLocalizationsEn();

    Future<void> pumpView(
      WidgetTester tester, {
      HomeContent? content,
      bool failed = false,
      VoidCallback? onRetry,
    }) => pumpControl(
      tester,
      StudioHomeView(
        greeting: HomeGreeting.morning,
        content: content,
        failed: failed,
        artworkOf: (_, {large = false}) => null,
        onHistory: () {},
        onSettings: () {},
        onMood: (_) {},
        onOpenAlbum: (_) {},
        onOpenLikedSongs: () {},
        onOpenMix: (_) {},
        onSeeAllNew: () {},
        onStats: () {},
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

      expect(find.text('Good morning'), findsOneWidget);
      expect(find.byType(OffbeatChip), findsNothing);
      expect(find.text('Nothing here yet'), findsNothing);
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

    test('listening time: minutes, whole hours, hours and minutes', () {
      String text(Duration d) => StudioHomeView.listenedText(l10n, d);

      expect(text(Duration.zero), '0 min');
      expect(text(const Duration(seconds: 59)), '0 min');
      expect(text(const Duration(minutes: 45, seconds: 30)), '45 min');
      expect(text(const Duration(hours: 2)), '2 hr');
      expect(text(const Duration(hours: 6, minutes: 12)), '6 hr 12 min');
    });

    test('the summary type the teaser reads', () {
      expect(ListeningSummary.none.listened, Duration.zero);
      expect(ListeningSummary.none.topArtist, isNull);
    });
  });
}
