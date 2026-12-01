// WI-026 session 3: S-03 Music access, started on fakes. The controller
// asks for access, scans or shows the denied state, re-checks when the app
// comes back from the settings, and finishes first run; the screen shows
// the reason, "Allow access" and "Not now", and after a refusal what
// happened with "Open settings" and "Not now" (AC3: "Not now" continues to
// an empty library). Fictional tracks only.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/first_run/choose_mode_page.dart';
import 'package:offbeat_music/app/first_run/music_access_controller.dart';
import 'package:offbeat_music/app/first_run/music_access_page.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/startup/app_startup.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../features/library/domain/fixtures.dart';
import '../startup/fake_startup.dart';
import 'support.dart';

Track track(int n) => sampleTrack().copyWith(
  id: MediaId.mediaStore(n),
  uri: 'content://media/external/audio/media/$n',
  title: 'Song $n',
);

const reason =
    'Offbeat reads the songs stored on this phone so you can play them '
    'here. Nothing leaves your phone.';
const deniedBody =
    "Offbeat can't read the songs on this phone. Open settings, choose "
    'Permissions, and allow Music and audio.';

Future<int> trackCount(FakeStartup app) async =>
    (await DriftTrackRepository(app.database).all()).length;

void main() {
  group('MusicAccessController', () {
    late FakeStartup app;
    late ProviderContainer container;

    Future<MusicAccessController> start(FakeStartup startup) async {
      app = startup;
      container = ProviderContainer(overrides: app.overrides);
      addTearDown(() async {
        container.dispose();
        await app.dispose();
      });
      await container.read(appReadyProvider.future);
      return container.read(musicAccessControllerProvider.notifier);
    }

    MusicAccessState state() => container.read(musicAccessControllerProvider);

    test('starts by asking, and asks nothing by itself', () async {
      await start(FakeStartup());
      expect(state().step, MusicAccessStep.asking);
      expect(app.source.requestCount, 0);
    });

    test('allowed: scans with progress, then is done', () async {
      final controller = await start(FakeStartup());
      app.source
        ..answerOnRequest = MusicAccess.granted
        ..batchSize = 2;
      for (var n = 1; n <= 5; n++) {
        app.source.put(track(n));
      }
      final steps = <MusicAccessStep>[];
      container.listen(
        musicAccessControllerProvider,
        (_, next) => steps.add(next.step),
      );

      await controller.allow();

      expect(app.source.requestCount, 1);
      expect(steps.first, MusicAccessStep.requesting);
      expect(steps, contains(MusicAccessStep.scanning));
      expect(state().step, MusicAccessStep.scanned);
      expect(state().result!.added, 5);
      expect(await trackCount(app), 5);
    });

    test('refused: the denied state; coming back with access scans', () async {
      final controller = await start(FakeStartup());
      app.source
        ..answerOnRequest = MusicAccess.denied
        ..put(track(1));

      await controller.allow();
      expect(state().step, MusicAccessStep.denied);

      await controller.recheck();
      expect(state().step, MusicAccessStep.denied, reason: 'still refused');

      app.source.access = MusicAccess.granted;
      await controller.recheck();
      expect(state().step, MusicAccessStep.scanned);
      expect(await trackCount(app), 1);
    });

    test('"Allow access" again from the denied state asks again', () async {
      final controller = await start(FakeStartup());
      app.source.answerOnRequest = MusicAccess.denied;
      await controller.allow();
      app.source.answerOnRequest = MusicAccess.granted;
      await controller.allow();
      expect(app.source.requestCount, 2);
      expect(state().step, MusicAccessStep.scanned);
    });

    test(
      '"Open settings" opens them; a failure to open is not fatal',
      () async {
        final controller = await start(FakeStartup());
        await controller.openSettings();
        expect(app.source.openSettingsCount, 1);
      },
    );

    test('recheck does nothing unless access was refused', () async {
      final controller = await start(FakeStartup(access: MusicAccess.granted));
      await controller.recheck();
      expect(state().step, MusicAccessStep.asking);
      expect(app.source.baselines, isEmpty, reason: 'no scan');
    });

    test(
      'a start-up rescan still running ends before the first scan',
      () async {
        // Access was already granted at start-up, so start-up rescans; S-03's
        // scan must wait for it (the scanner runs one scan at a time).
        final controller = await start(
          FakeStartup(access: MusicAccess.granted),
        );
        app.source.put(track(1));
        await controller.allow();
        expect(state().step, MusicAccessStep.scanned);
        expect(await trackCount(app), 1);
      },
    );

    test('a failed scan can be tried again', () async {
      final controller = await start(FakeStartup());
      app.source
        ..answerOnRequest = MusicAccess.granted
        ..failBeforeBatch = 0
        ..put(track(1));
      await controller.allow();
      expect(state().step, MusicAccessStep.failed);

      app.source.failBeforeBatch = null;
      await controller.retry();
      expect(state().step, MusicAccessStep.scanned);
    });

    test('finish completes first run', () async {
      final controller = await start(FakeStartup());
      expect(container.read(firstRunCompleteSettingProvider), isFalse);
      await controller.finish();
      expect(container.read(firstRunCompleteSettingProvider), isTrue);
      expect(
        container.read(settingsRepositoryProvider).firstRunComplete,
        isTrue,
      );
    });
  });

  group('S-03 in the app', () {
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

    /// Starts on fakes and goes Welcome → S-06 → [mode] → S-03.
    Future<void> openAccess(
      WidgetTester tester, {
      AppMode mode = AppMode.simple,
      MusicAccess answer = MusicAccess.denied,
    }) async {
      app = FakeStartup()..source.answerOnRequest = answer;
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
      await tester.pumpAndSettle();
      await scrollAndTap(tester, find.text('Get started'));
      await scrollAndTap(
        tester,
        answerLabel(mode == AppMode.simple ? 'Simple' : 'Studio'),
      );
      expect(location(), AppRoutes.musicAccess);
    }

    for (final mode in AppMode.values) {
      testWidgets('${mode.name}: the reason, three points, "Allow access" '
          'and "Not now"', (tester) async {
        await openAccess(tester, mode: mode);

        expect(find.text('Let Offbeat find your music'), findsOneWidget);
        expect(find.text(reason), findsOneWidget);
        for (final point in [
          'Songs, albums and playlists appear in your Library',
          'New files are picked up when you add them',
          'You can change this in Settings at any time',
        ]) {
          expect(find.text(point), findsOneWidget);
        }
        expect(find.text('Allow access'), findsOneWidget);
        expect(find.text('Not now'), findsOneWidget);
        expect(app.source.requestCount, 0, reason: 'only on "Allow access"');
      });
    }

    testWidgets('AC3: refused → explains, offers "Open settings" and "Not '
        'now"; "Not now" opens an empty library', (tester) async {
      await openAccess(tester, mode: AppMode.studio);
      await scrollAndTap(tester, find.text('Allow access'));

      expect(app.source.requestCount, 1);
      expect(find.text('No access to your music'), findsOneWidget);
      expect(find.text(deniedBody), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(find.text('Allow access'), findsNothing);
      expect(
        find.text('New files are picked up when you add them'),
        findsNothing,
      );

      await scrollAndTap(tester, find.text('Open settings'));
      expect(app.source.openSettingsCount, 1);

      await scrollAndTap(tester, find.text('Not now'));
      expect(location(), AppRoutes.studioHome);
      expect(container.read(firstRunCompleteSettingProvider), isTrue);
      expect(await tester.runAsync(() => trackCount(app)), 0);
      expect(router().canPop(), isFalse, reason: 'no way back into first run');
    });

    testWidgets('"Not now" before asking also opens the mode\'s Home', (
      tester,
    ) async {
      await openAccess(tester);
      await scrollAndTap(tester, find.text('Not now'));
      expect(location(), AppRoutes.simpleHome);
      expect(container.read(firstRunCompleteSettingProvider), isTrue);
      expect(app.source.requestCount, 0);
    });

    testWidgets('access given in the settings is noticed when the app comes '
        'back', (tester) async {
      await openAccess(tester);
      await scrollAndTap(tester, find.text('Allow access'));
      expect(find.text('No access to your music'), findsOneWidget);

      app.source
        ..access = MusicAccess.granted
        ..put(track(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(
        container.read(musicAccessControllerProvider).step,
        isNot(MusicAccessStep.denied),
      );
      expect(find.text('No access to your music'), findsNothing);
    });

    testWidgets('back returns to the mode question', (tester) async {
      await openAccess(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(location(), AppRoutes.chooseMode);
      expect(find.byType(ChooseModePage), findsOneWidget);
    });

    group('layout', () {
      for (final size in const [Size(360, 640), Size(430, 932)]) {
        for (final scale in const [1.0, 2.0]) {
          testWidgets('asking and denied fit at ${size.width.toInt()} × '
              '${size.height.toInt()}, text ×$scale', (tester) async {
            tester.view
              ..physicalSize = size * 3
              ..devicePixelRatio = 3;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            await openAccess(tester);
            expect(tester.takeException(), isNull);
            expect(find.byType(MusicAccessPage), findsOneWidget);

            await scrollAndTap(tester, find.text('Allow access'));
            expect(tester.takeException(), isNull);
            await scrollAndTap(tester, find.text('Not now'));
            expect(location(), AppRoutes.simpleHome);
          });
        }
      }
    });
  });
}
