// Shared by the Now Playing screen tests of both modes (WI-036): the app on
// fakes (test/app/startup/fake_startup.dart) with WI-023's seeded library
// (fictional tracks), a queue of seeded tracks, and Now Playing opened from
// the dock as a person opens it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/app.dart';
import 'package:offbeat_music/app/router.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/player/data/audio_output_providers.dart';
import 'package:offbeat_music/features/player/data/output_volume_providers.dart';
import 'package:offbeat_music/features/player/data/screen_awake_providers.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_page.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../app/startup/fake_startup.dart';
import '../../library/data/seeded_library.dart';
import 'now_playing_support.dart';

/// The app in a mode with a queue, and what the tests do with it.
final class NowPlayingApp {
  NowPlayingApp._(
    this.tester,
    this.mode,
    this.app,
    this.router,
    this.container,
    this.outputs,
    this.waveforms,
    this.spectra,
    this.volume,
    this.switcher,
    this.screen,
  );

  /// Starts the app in [mode] on the seeded library (dark, or [theme]) and
  /// queues [queue] (paused, from the first), at the mode's Home.
  static Future<NowPlayingApp> launch(
    WidgetTester tester,
    AppMode mode, {
    List<(int, int)> queue = const [(0, 0), (1, 0), (2, 0)],
    ThemeMode theme = ThemeMode.dark,
    List<Override> overrides = const [],
  }) async {
    final AppDatabase db = (await tester.runAsync(
      () => openSeededLibrary(closeStreamsSynchronously: true),
    ))!;
    final app = FakeStartup(
      storedSettings: {
        'settings.firstRunComplete': true,
        'settings.appMode': mode.name,
        'settings.themeMode': theme.name,
      },
      database: db,
    );
    final outputs = FakeOutputs();
    final waveforms = FakeWaveforms();
    final spectra = FakeSpectra();
    final volume = FakeOutputVolume();
    final switcher = FakeOutputSwitcher();
    final screen = FakeScreenAwake();
    final container = ProviderContainer(
      overrides: [
        ...app.overrides,
        audioOutputsSourceProvider.overrideWithValue(outputs.stream),
        outputVolumeControlProvider.overrideWithValue(volume),
        outputSwitcherProvider.overrideWithValue(switcher),
        screenAwakeProvider.overrideWithValue(screen),
        ...waveforms.overrides,
        ...spectra.overrides,
        ...overrides,
      ],
    );
    addTearDown(() async {
      container.dispose();
      await app.dispose();
    });
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OffbeatApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (queue.isNotEmpty) {
      await app.handler.setQueue([
        for (final (album, n) in queue) seedItem(album, n),
      ]);
    }
    await settle(tester);
    return NowPlayingApp._(
      tester,
      mode,
      app,
      router,
      container,
      outputs,
      waveforms,
      spectra,
      volume,
      switcher,
      screen,
    );
  }

  final WidgetTester tester;
  final AppMode mode;
  final FakeStartup app;
  final GoRouter router;
  final ProviderContainer container;

  /// The phone's outputs (Studio's output chip).
  final FakeOutputs outputs;

  /// Makes the waveforms (Studio's seek).
  final FakeWaveforms waveforms;

  /// Makes the visualizer's spectra (WI-060).
  final FakeSpectra spectra;

  /// The phone's media volume (the Output sheet, WI-044).
  final FakeOutputVolume volume;

  /// Android's output switcher ("Choose another device", WI-044).
  final FakeOutputSwitcher switcher;

  /// Whether the screen is kept on (Car mode, WI-044).
  final FakeScreenAwake screen;

  String location() => Uri.decodeComponent(router.state.uri.toString());

  /// `/s/home/now-playing` or `/x/home/now-playing`.
  String get nowPlaying => AppRoutes.nowPlaying(mode);

  /// Opens Now Playing above the Home tab (as the dock does).
  Future<void> open() async {
    unawaited(router.push(nowPlaying));
    await settle(tester);
    expect(find.byType(NowPlayingPage), findsOneWidget);
  }

  /// Lets the handler, the database and the frames settle.
  static Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> settleAll() => settle(tester);
}
