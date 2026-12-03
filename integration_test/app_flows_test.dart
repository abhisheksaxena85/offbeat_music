// WI-052 AC3: the app's main flows, driven through its screens on an
// Android emulator or phone (iOS: N/A, ADR-009). The app runs on the same
// fakes as the widget tests (`test/app/startup/fake_startup.dart`: an
// in-memory database, the fake music source with a few fictional tracks,
// the fake playback engine), so the flows need no music on the device:
//
//   flutter test integration_test/app_flows_test.dart -d <device>
//
// Flows, in each mode: the first run (Welcome → mode → Music access →
// Home); play, pause and skip; a mode switch while playing; a new playlist
// with a song in it; search and play.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/mode_switch.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/simple/simple_shell.dart';
import 'package:offbeat_music/app/shells/studio/studio_shell.dart';
import 'package:offbeat_music/app/startup/app_startup.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../test/app/first_run/support.dart';
import '../test/app/startup/fake_startup.dart';
import '../test/features/library/data/source/fake_music_source.dart';

/// The fictional songs on the "phone": distinct titles to search for.
const List<String> _titles = [
  'Harbour Lights',
  'Paper Moons',
  'Copper Rain',
  'Slow Orchard',
  'Night Ferry',
  'Glass Meadow',
];

List<Track> _phone() => [
  for (var i = 0; i < _titles.length; i++)
    sourceTrack(i + 1, album: 10 + i ~/ 3, title: _titles[i]),
];

/// Pumps until [finder] finds something or [timeout] passes: the database
/// and the scan run on real time on a device.
Future<void> _waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      final shown = [
        for (final e in find.byType(Text).evaluate()) ?(e.widget as Text).data,
      ];
      throw TestFailure('Timed out waiting for $finder; shown: $shown');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps until [condition] holds or [timeout] passes.
Future<void> _waitUntil(
  WidgetTester tester,
  bool Function() condition, {
  required String what,
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) throw TestFailure('Timed out: $what');
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _waitFor(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FakeStartup app;
  late ProviderContainer container;

  GoRouter router() => container.read(routerProvider);
  String location() => router().state.uri.path;

  Future<void> start(WidgetTester tester, FakeStartup startup) async {
    // Reduce motion: Simple's dock sleeve turns while music plays.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    app = startup;
    _phone().forEach(app.source.put);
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

  Future<void> stop(WidgetTester tester) async {
    await app.handler.pause();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (mode, name) in [
    (AppMode.simple, 'Simple'),
    (AppMode.studio, 'Studio'),
  ]) {
    testWidgets('$name: first run: Welcome → $name → Music access (allow, '
        'scan, Continue) → Home', (tester) async {
      await start(
        tester,
        FakeStartup()..source.answerOnRequest = MusicAccess.granted,
      );

      await _tap(tester, find.text('Get started'));
      await _tap(tester, answerLabel(name));
      expect(container.read(appModeSettingProvider), mode);
      await _tap(tester, find.text('Allow access'));
      await _waitFor(tester, find.text('6 songs in 2 albums'));
      await _tap(tester, find.text('Continue'));

      await _waitUntil(
        tester,
        () => location() == AppRoutes.home(mode),
        what: '$name Home',
      );
      expect(container.read(firstRunCompleteSettingProvider), isTrue);
      expect(
        find.byType(mode == AppMode.simple ? SimpleShell : StudioShell),
        findsOneWidget,
      );
      await stop(tester);
    });

    testWidgets('$name: play, pause, skip; switch mode while playing; a new '
        'playlist with a song; search and play', (tester) async {
      await start(
        tester,
        FakeStartup(
          access: MusicAccess.granted,
          storedSettings: {
            'settings.firstRunComplete': true,
            'settings.appMode': mode.name,
            'settings.libraryList.${mode.name}': 'songs',
          },
        ),
      );
      final handler = app.handler;
      // Start-up opens Home, then its rescan stores the phone's songs.
      await _waitUntil(
        tester,
        () => location() == AppRoutes.home(mode),
        what: '$name Home',
      );
      await tester.runAsync(() => container.read(startupRescanProvider.future));

      // Play: a song in the Library's Songs list.
      router().go(AppRoutes.tab(mode, ShellTab.library));
      await _tap(tester, find.text('Paper Moons'));
      await _waitUntil(
        tester,
        () => handler.playbackState.value.playing,
        what: 'playing',
      );
      expect(handler.mediaItem.value?.title, 'Paper Moons');

      // Pause and play from the dock.
      await _tap(tester, find.bySemanticsLabel('Pause'));
      await _waitUntil(
        tester,
        () => !handler.playbackState.value.playing,
        what: 'paused',
      );
      await _tap(tester, find.bySemanticsLabel('Play'));
      await _waitUntil(
        tester,
        () => handler.playbackState.value.playing,
        what: 'playing again',
      );

      // Skip: Studio's dock has Next; Simple's is in Now Playing.
      final before = handler.mediaItem.value?.id;
      if (mode == AppMode.simple) {
        await _tap(tester, find.bySemanticsLabel(RegExp('^Open player')));
      }
      // The skip button (Now Playing also has the next song's sleeve
      // with that label).
      await _tap(
        tester,
        find.byWidgetPredicate(
          (w) => w is OffbeatIconButton && w.semanticLabel == 'Next track',
        ),
      );
      await _waitUntil(
        tester,
        () => handler.mediaItem.value?.id != before,
        what: 'the next song',
      );
      final current = handler.mediaItem.value;
      if (mode == AppMode.simple) {
        router().pop();
        await tester.pump(const Duration(milliseconds: 500));
      }

      // Switch mode while playing: same song, still playing.
      final other = mode == AppMode.simple ? AppMode.studio : AppMode.simple;
      await container.read(modeSwitchProvider).switchTo(other);
      await _waitFor(
        tester,
        find.byType(other == AppMode.simple ? SimpleShell : StudioShell),
      );
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.mediaItem.value, current);

      // A new playlist with a song: Track options → Add to playlist → New
      // playlist → Create.
      final library = AppRoutes.tab(other, ShellTab.library);
      final song = _phone().firstWhere((t) => t.title == 'Copper Rain');
      router().go(
        ShellScreens.addToPlaylist.locationUnder(
          ShellScreens.trackOptions.locationUnder(library, {
            'trackId': song.id.value,
          }),
        ),
      );
      await _tap(tester, find.text('New playlist'));
      await _waitFor(tester, find.byType(EditableText));
      await tester.enterText(find.byType(EditableText).last, 'Road trip');
      await tester.pump();
      await _tap(tester, find.widgetWithText(OffbeatPillButton, 'Create'));
      await _waitFor(tester, find.text('Added'));
      final made = (await tester.runAsync(
        () => DriftPlaylistRepository(app.database).all(),
      ))!.singleWhere((p) => p.name == 'Road trip');
      final entries = await tester.runAsync(
        () => DriftPlaylistRepository(app.database).entries(made.id),
      );
      expect(entries!.map((e) => e.trackId), [song.id]);

      // Search and play: the top result's play button.
      router().go(AppRoutes.tab(other, ShellTab.search));
      await _tap(tester, find.text('Songs, artists or a lyric'));
      await _waitFor(tester, find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'night ferry');
      await _tap(tester, find.bySemanticsLabel('Play Night Ferry'));
      await _waitUntil(
        tester,
        () => handler.mediaItem.value?.title == 'Night Ferry',
        what: 'Night Ferry playing',
      );
      expect(handler.playbackState.value.playing, isTrue);

      await stop(tester);
    });
  }
}
