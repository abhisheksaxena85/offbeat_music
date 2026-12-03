// Shared by the Library screen tests of both modes (WI-033): the app on fakes
// (test/app/startup/fake_startup.dart) with WI-023's seeded library (240
// fictional tracks, 4 playlists, 4 liked songs), opened at the mode's
// Library tab.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/design/components/controls/chips.dart';
import 'package:offbeat_music/features/library/data/drift_pin_repository.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_page.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../app/routes/support.dart';
import '../../../app/startup/fake_startup.dart';
import '../data/seeded_library.dart';

/// The app at [mode]'s Library, and what the tests do with it.
final class LibraryApp {
  LibraryApp._(
    this.tester,
    this.mode,
    this.app,
    this.router,
    this.container,
    this.db,
  );

  /// Starts the app in [mode] on the seeded library with [pins] (oldest
  /// first), at the Library tab. With [onPhone] (WI-045), the phone's
  /// music source holds the seeded tracks and grants access, so a scan
  /// keeps them (and folder rules can leave some out). On by default since
  /// WI-052: songs stored without access is the "access taken away" state,
  /// which shows a banner over the Library.
  static Future<LibraryApp> launch(
    WidgetTester tester,
    AppMode mode, {
    List<PinTarget> pins = const [],
    bool onPhone = true,
  }) async {
    final db = (await tester.runAsync(() async {
      final db = await openSeededLibrary(closeStreamsSynchronously: true);
      final store = DriftPinRepository(db);
      for (final (i, pin) in pins.indexed) {
        await store.pin(pin, at: DateTime.utc(2026, 11, 30, 12, i));
      }
      return db;
    }))!;
    final app = FakeStartup(
      storedSettings: {
        'settings.firstRunComplete': true,
        'settings.appMode': mode.name,
      },
      database: db,
      access: onPhone ? MusicAccess.granted : MusicAccess.denied,
    );
    if (onPhone) seedTracks.forEach(app.source.put);
    final (:router, :container) = await launchApp(tester, startup: app);
    await tester.pumpAndSettle();
    router.go(libraryLocation(mode));
    await settle(tester);
    expect(find.byType(LibraryPage), findsOneWidget);
    return LibraryApp._(tester, mode, app, router, container, db);
  }

  /// Starts the app in [mode] with an empty library and the phone's music
  /// [access], at the Library tab (S-72).
  static Future<LibraryApp> launchEmpty(
    WidgetTester tester,
    AppMode mode, {
    required MusicAccess access,
  }) async {
    final app = FakeStartup(
      storedSettings: {
        'settings.firstRunComplete': true,
        'settings.appMode': mode.name,
      },
      access: access,
    );
    final (:router, :container) = await launchApp(tester, startup: app);
    await tester.pumpAndSettle();
    router.go(libraryLocation(mode));
    await settle(tester);
    expect(find.byType(LibraryPage), findsOneWidget);
    return LibraryApp._(tester, mode, app, router, container, app.database);
  }

  final WidgetTester tester;
  final AppMode mode;
  final FakeStartup app;
  final GoRouter router;
  final ProviderContainer container;
  final AppDatabase db;

  /// `/s/library` or `/x/library`.
  String get library => libraryLocation(mode);

  String location() => Uri.decodeComponent(router.state.uri.toString());

  /// This mode's Library choices.
  LibraryChoices get choices =>
      container.read(libraryControllerProvider.notifier).choicesIn(mode);

  /// The Library's vertical scroll view.
  Finder scroll() => find.descendant(
    of: find.byType(LibraryPage),
    matching: find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ),
  );

  /// Shows the chip [label] (scrolls back up to the chips first) and lets
  /// its list load.
  Future<void> showChip(String label) async {
    final chip = find.widgetWithText(OffbeatChip, label);
    await tester.scrollUntilVisible(chip, -300, scrollable: scroll());
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await settleData();
  }

  Future<void> scrollTo(Finder finder) async {
    await tester.scrollUntilVisible(finder, 120, scrollable: scroll());
    await tester.pumpAndSettle();
  }

  /// Lets drift's watched queries and the database writes they follow run
  /// (they need real async time), then settles the frames.
  static Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> settleData() => settle(tester);

  /// Long-presses [finder] and lets the pin reach the Pinned row.
  Future<void> longPress(Finder finder) async {
    await tester.longPress(finder);
    await settleData();
  }

  /// The stored pins, oldest first.
  Future<List<PinTarget>> storedPins() async =>
      (await tester.runAsync(() => DriftPinRepository(db).pinned().first))!
          .map((item) => item.target)
          .toList();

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
