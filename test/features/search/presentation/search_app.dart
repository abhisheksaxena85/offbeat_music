// Shared by the Search screen tests of both modes (WI-032): the app on fakes
// (test/app/startup/fake_startup.dart) with WI-023's seeded library, the
// search samples and given recent searches, opened at the mode's Search tab.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_recent_search_repository.dart';
import 'package:offbeat_music/features/library/domain/recent_search.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_page.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_screen_controller.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../app/routes/support.dart';
import '../../../app/startup/fake_startup.dart';
import '../../library/data/seeded_library.dart';
import '../search_samples.dart';

/// The app at [mode]'s Search, and what the tests do with it.
final class SearchApp {
  SearchApp._(
    this.tester,
    this.mode,
    this.app,
    this.router,
    this.container,
    this.db,
  );

  /// Starts the app in [mode] on the seeded library with the search samples
  /// and [recent] searches (newest first), at the Search tab.
  static Future<SearchApp> launch(
    WidgetTester tester,
    AppMode mode, {
    List<String> recent = const [],
  }) async {
    final db = (await tester.runAsync(() async {
      final db = await openSeededLibrary(closeStreamsSynchronously: true);
      await addSearchSamples(db);
      final store = DriftRecentSearchRepository(db);
      for (final (i, query) in recent.reversed.indexed) {
        await store.save(
          RecentSearch(
            query: query,
            searchedAt: DateTime.utc(2026, 11, 30, 12, i),
          ),
        );
      }
      return db;
    }))!;
    final app = FakeStartup(
      storedSettings: {
        'settings.firstRunComplete': true,
        'settings.appMode': mode.name,
      },
      database: db,
    );
    final (:router, :container) = await launchApp(tester, startup: app);
    await tester.pumpAndSettle();
    router.go(searchLocation(mode));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    return SearchApp._(tester, mode, app, router, container, db);
  }

  final WidgetTester tester;
  final AppMode mode;
  final FakeStartup app;
  final GoRouter router;
  final ProviderContainer container;
  final AppDatabase db;

  /// `/s/search` or `/x/search`.
  String get search => searchLocation(mode);
  String get results => '$search/results';

  String location() => Uri.decodeComponent(router.state.uri.toString());

  SearchState get state => container.read(searchScreenControllerProvider);

  /// Results' vertical scroll view.
  Finder resultsScroll() => find.descendant(
    of: find.byType(SearchResultsPage),
    matching: find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ),
  );

  /// The field's text on Results.
  String get fieldText =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  /// Opens Results from the field (if not there) and types [text], then
  /// lets the 150 ms debounce and the search run.
  Future<void> type(String text) async {
    if (find.byType(SearchResultsPage).evaluate().isEmpty) {
      await tester.tap(find.text('Songs, artists or a lyric'));
      await tester.pumpAndSettle();
    } else if (find.byType(TextField).evaluate().isEmpty) {
      // The field scrolls with the results, as drawn.
      await tester.scrollUntilVisible(
        find.byType(TextField),
        -200,
        scrollable: resultsScroll(),
      );
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(Finder finder) async {
    await tester.scrollUntilVisible(finder, 120, scrollable: resultsScroll());
    await tester.pumpAndSettle();
  }

  /// Lets a started queue reach the fake engine.
  Future<void> settlePlayback() async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Pauses, so the player's periodic timers stop before the test ends.
  Future<void> stopPlayback() async {
    await app.handler.pause();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// The stored recent searches, newest first.
  Future<List<String>> storedRecent() async =>
      (await tester.runAsync(() => DriftRecentSearchRepository(db).all()))!
          .map((s) => s.query)
          .toList();
}

/// A [size] screen at [textScale] for the rest of the test.
void setScreen(WidgetTester tester, Size size, double textScale) {
  tester.view
    ..physicalSize = size * 3
    ..devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}
