// WI-026 session 4. AC1: a widget test walks Launch → Welcome → question →
// mode → Music access (fake source: allow → scan → Continue) → that mode's
// Home (Simple Home since WI-030, Studio Home since WI-031), for both modes. Also the scan card (progress,
// counts, "Continue" while the scan goes on) and a failed scan. Started on
// fakes (test/app/startup/fake_startup.dart); fictional tracks only.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/first_run/choose_mode_page.dart';
import 'package:offbeat_music/app/first_run/launch_page.dart';
import 'package:offbeat_music/app/first_run/music_access_controller.dart';
import 'package:offbeat_music/app/first_run/music_access_page.dart';
import 'package:offbeat_music/app/first_run/welcome_page.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/features/home/presentation/simple/simple_home_page.dart';
import 'package:offbeat_music/features/home/presentation/studio/studio_home_page.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../features/library/domain/fixtures.dart';
import '../startup/fake_startup.dart';
import 'support.dart';

/// Fictional track n on album `album`.
Track track(int n, {int album = 1}) => sampleTrack().copyWith(
  id: MediaId.mediaStore(n),
  uri: 'content://media/external/audio/media/$n',
  title: 'Song $n',
  albumId: MediaId.mediaStore(1000 + album),
);

/// A widget test that ends by unmounting the app and pumping: drift closes
/// a watched query with a timer, and the framework checks for pending
/// timers before tear-down callbacks run.
void flowTest(String description, WidgetTesterCallback body) =>
    testWidgets(description, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

void main() {
  late FakeStartup app;
  late ProviderContainer container;

  GoRouter router() => container.read(routerProvider);
  String location() => router().state.uri.path;

  Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// A fresh install whose phone holds [tracks]; the person will allow
  /// access.
  Future<void> install(WidgetTester tester, List<Track> tracks) async {
    app = FakeStartup()..source.answerOnRequest = MusicAccess.granted;
    tracks.forEach(app.source.put);
    container = ProviderContainer(overrides: app.overrides);
    addTearDown(() async {
      container.dispose();
      await app.dispose();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OffbeatApp(),
      ),
    );
  }

  /// The scanner does real file work (its artwork cache), which does not
  /// finish inside the widget test's fake time: let real time pass and pump
  /// until the scan has ended (or [until] is true).
  Future<void> settleScan(WidgetTester tester, {bool Function()? until}) async {
    bool done() =>
        until?.call() ??
        container.read(musicAccessControllerProvider).step !=
            MusicAccessStep.scanning;
    for (var i = 0; i < 300 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    expect(done(), isTrue, reason: 'the scan did not settle');
    await tester.pumpAndSettle();
  }

  Future<int> storedTracks(WidgetTester tester) async =>
      (await tester.runAsync(() => DriftTrackRepository(app.database).all()))!
          .length;

  group('AC1: the whole first run', () {
    for (final (mode, name, home) in [
      (AppMode.simple, 'Simple', AppRoutes.simpleHome),
      (AppMode.studio, 'Studio', AppRoutes.studioHome),
    ]) {
      flowTest('Launch → Welcome → question → $name → Music access '
          '(allow → scan → Continue) → $name Home', (tester) async {
        await install(tester, [
          for (var n = 1; n <= 6; n++) track(n, album: n.isEven ? 1 : 2),
        ]);

        // S-01 Launch on the first frame.
        expect(find.byType(LaunchPage), findsOneWidget);
        expect(location(), AppRoutes.start);

        // S-02 Welcome.
        await tester.pumpAndSettle();
        expect(find.byType(WelcomePage), findsOneWidget);
        await scrollAndTap(tester, find.text('Get started'));

        // S-06 Choose your mode.
        expect(find.byType(ChooseModePage), findsOneWidget);
        await scrollAndTap(tester, answerLabel(name));
        expect(container.read(appModeSettingProvider), mode);

        // S-03 Music access: allow → scan.
        expect(find.byType(MusicAccessPage), findsOneWidget);
        expect(app.source.requestCount, 0);
        await scrollAndTap(tester, find.text('Allow access'));
        expect(app.source.requestCount, 1);
        await settleScan(tester);
        expect(find.text('Finding your music'), findsOneWidget);
        expect(
          container.read(musicAccessControllerProvider).step,
          MusicAccessStep.scanned,
        );
        expect(find.text('6 songs in 2 albums'), findsOneWidget);
        expect(await storedTracks(tester), 6);

        // Continue → the mode's Home; first run is finished.
        await scrollAndTap(tester, find.text('Continue'));
        expect(location(), home);
        if (mode == AppMode.simple) {
          // Simple Home (WI-030) with the albums the scan found.
          expect(find.byType(SimpleHomePage), findsOneWidget);
          expect(find.text('Recently added'), findsOneWidget);
        } else {
          // Studio Home (WI-031) with the albums the scan found.
          expect(find.byType(StudioHomePage), findsOneWidget);
          expect(find.text('New for you'), findsOneWidget);
        }
        expect(container.read(firstRunCompleteSettingProvider), isTrue);
        expect(router().canPop(), isFalse);
        expect(
          launchDestination(
            firstRunComplete: container.read(firstRunCompleteSettingProvider),
            mode: container.read(appModeSettingProvider),
          ),
          home,
          reason: 'the next launch opens this Home',
        );
      });
    }
  });

  group('scan card', () {
    /// Goes to S-03 (Simple) and allows access; the scan waits before
    /// [holdBatch] until [release] completes.
    Future<Completer<void>> allowWithHeldScan(
      WidgetTester tester, {
      required int holdBatch,
      required int tracks,
    }) async {
      await install(tester, [for (var n = 1; n <= tracks; n++) track(n)]);
      final release = Completer<void>();
      app.source
        ..batchSize = 2
        ..beforeBatch = (batch) async {
          if (batch == holdBatch) await release.future;
        };
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text('Get started'));
      await scrollAndTap(tester, answerLabel('Simple'));
      await scrollAndTap(tester, find.text('Allow access'));
      // Batches of 2 are read before batch [holdBatch] is held; the scanner
      // writes them later (it commits 250 at a time).
      final held = holdBatch * 2;
      await settleScan(
        tester,
        until: () =>
            container.read(musicAccessControllerProvider).progress?.read ==
            held,
      );
      return release;
    }

    flowTest('while scanning: progress with its value read out, songs so '
        'far, and "Continue" opens Home while the scan goes on', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final release = await allowWithHeldScan(tester, holdBatch: 2, tracks: 6);

      expect(
        container.read(musicAccessControllerProvider).step,
        MusicAccessStep.scanning,
      );
      expect(find.text('Finding your music'), findsOneWidget);
      // Counted from what is stored: nothing yet, the first 250 are
      // written together.
      expect(find.text('0 songs in 0 albums so far'), findsOneWidget);
      final bar = tester.getSemantics(find.bySemanticsLabel('Scan progress'));
      expect(bar.value, endsWith('%'));
      expect(find.text('Allow access'), findsNothing);

      await scrollAndTap(tester, find.text('Continue'));
      expect(location(), AppRoutes.simpleHome);
      expect(container.read(firstRunCompleteSettingProvider), isTrue);

      release.complete();
      await settleScan(tester);
      expect(
        container.read(musicAccessControllerProvider).step,
        MusicAccessStep.scanned,
      );
      expect(await storedTracks(tester), 6, reason: 'the scan went on');
      expect(
        container.read(firstRunCompleteSettingProvider),
        isTrue,
        reason: 'and first run stays finished',
      );
      handle.dispose();
    });

    flowTest('a failed scan says so and can be tried again', (tester) async {
      await install(tester, [track(1), track(2)]);
      app.source.failBeforeBatch = 0;
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text('Get started'));
      await scrollAndTap(tester, answerLabel('Studio'));
      await scrollAndTap(tester, find.text('Allow access'));
      await settleScan(tester);

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);

      app.source.failBeforeBatch = null;
      await scrollAndTap(tester, find.text('Try again'));
      await settleScan(tester);
      expect(find.text('2 songs in 1 album'), findsOneWidget);
      await scrollAndTap(tester, find.text('Continue'));
      expect(location(), AppRoutes.studioHome);
    });

    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        flowTest('fits at ${size.width.toInt()} × ${size.height.toInt()}, '
            'text ×$scale', (tester) async {
          tester.view
            ..physicalSize = size * 3
            ..devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final release = await allowWithHeldScan(
            tester,
            holdBatch: 1,
            tracks: 4,
          );
          expect(tester.takeException(), isNull);
          expect(find.text('Continue'), findsOneWidget);
          release.complete();
          await settleScan(tester);
          expect(tester.takeException(), isNull);
          await scrollAndTap(tester, find.text('Continue'));
          expect(location(), AppRoutes.simpleHome);
        });
      }
    }
  });

  test('the counts read like the artboard, with grouping and plurals', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(
      l10n.musicAccessScanCountSoFar(1248, 96),
      '1,248 songs in 96 albums so far',
    );
    expect(l10n.musicAccessScanCountSoFar(1, 1), '1 song in 1 album so far');
    expect(l10n.musicAccessScanCount(0, 0), '0 songs in 0 albums');
    expect(l10n.musicAccessScanCount(12345, 2), '12,345 songs in 2 albums');
  });
}
