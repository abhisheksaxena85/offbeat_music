// WI-044 session 3: Car mode (S-40, `B-S40-CarMode`), Studio only, in the
// app on fakes (opened from the Studio tab) and alone at two phone sizes ×
// two text sizes: the title and artist, the progress, the very large
// transport, Like, Up next (opens Up Next over Car mode), Leave; the
// screen kept on while open; no voice search (ADR-008).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/dock_parts.dart';
import 'package:offbeat_music/design/components/music/track_time.dart';
import 'package:offbeat_music/features/player/presentation/shared/car_mode_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/up_next_page.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_car_mode_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../now_playing_app.dart';
import '../now_playing_support.dart';

/// The app in Studio with Car mode opened from the Studio tab.
Future<NowPlayingApp> _open(WidgetTester tester, {bool queue = true}) async {
  useScreen(tester, artboardPhone);
  final app = await NowPlayingApp.launch(
    tester,
    AppMode.studio,
    queue: queue ? const [(0, 0), (1, 0), (2, 0)] : const [],
  );
  app.router.go('/x/studio');
  await app.settleAll();
  await tester.tap(find.text('Car mode').first);
  await app.settleAll();
  expect(find.byType(CarModePage), findsOneWidget);
  return app;
}

/// A fictional track for the layout cases.
NowPlayingTrack _fake(String title, String artist) => NowPlayingTrack(
  id: 'fake:$title',
  title: title,
  artist: artist,
  album: 'Fictional album',
  duration: const Duration(minutes: 3, seconds: 42),
);

NowPlayingTrack _track(NowPlayingApp app) =>
    app.container.read(nowPlayingTrackProvider)!;

void main() {
  testWidgets('the Studio tab opens Car mode above the shell: the title and '
      'artist, the progress, the transport, Like and Up next with the next '
      'song; no voice search', (tester) async {
    final app = await _open(tester);
    expect(app.location(), '/x/studio/car-mode');
    final track = _track(app);
    final next = app.container.read(nowPlayingNextProvider)!;
    expect(find.text('Car mode'), findsOneWidget);
    expect(find.text(track.title), findsOneWidget);
    expect(find.text(track.artist), findsOneWidget);
    expect(find.text(next.title), findsOneWidget);
    expect(find.bySemanticsLabel('Leave car mode'), findsOneWidget);
    expect(find.bySemanticsLabel('Previous track'), findsOneWidget);
    expect(find.bySemanticsLabel('Play'), findsOneWidget);
    expect(find.bySemanticsLabel('Next track'), findsOneWidget);
    expect(find.bySemanticsLabel('Like'), findsOneWidget);
    expect(find.bySemanticsLabel('Up next: ${next.title}'), findsOneWidget);
    expect(find.textContaining('Say a song'), findsNothing);
    expect(
      tester.getSemantics(find.byType(CarModeProgress)),
      matchesSemantics(
        label: 'Position in track',
        value: '0:00 of ${formatTrackTime(track.duration)}',
      ),
    );
    // The artboard's sizes on its 390 px phone.
    expect(tester.getSize(find.byType(CarModeSkipButton).first).width, 96);
    expect(
      tester.getSize(find.byType(OffbeatPlayPauseButton)),
      const Size(136, 136),
    );
    expect(tester.getSize(find.byType(CarModeProgress)).height, 10);
  });

  testWidgets('the screen stays on while Car mode is open; Leave goes back '
      'to the Studio tab and lets it turn off', (tester) async {
    final app = await _open(tester);
    expect(app.screen.asked, [true]);
    await tester.tap(find.bySemanticsLabel('Leave car mode'));
    await app.settleAll();
    expect(find.byType(CarModePage), findsNothing);
    expect(app.location(), '/x/studio');
    expect(app.screen.asked, [true, false]);
    expect(app.screen.on, isFalse);
  });

  testWidgets('the transport plays, pauses and skips; Like toggles the song', (
    tester,
  ) async {
    final app = await _open(tester);
    final first = _track(app);

    await tester.tap(find.bySemanticsLabel('Play'));
    await app.settleAll();
    expect(app.app.handler.playbackState.value.playing, isTrue);
    expect(find.bySemanticsLabel('Pause'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await app.settleAll();
    expect(app.app.handler.playbackState.value.playing, isFalse);

    await tester.tap(find.bySemanticsLabel('Next track'));
    await app.settleAll();
    final second = _track(app);
    expect(second.id, isNot(first.id));
    expect(find.text(second.title), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Previous track'));
    await app.settleAll();
    expect(_track(app).id, first.id);

    // Like toggles the song (the seeded library likes some already).
    final before = app.container.read(nowPlayingLikedProvider);
    await tester.tap(find.bySemanticsLabel('Like'));
    await app.settleAll();
    expect(app.container.read(nowPlayingLikedProvider), !before);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Like')),
      matchesSemantics(
        label: 'Like',
        isButton: true,
        hasToggledState: true,
        isToggled: !before,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
  });

  testWidgets('Up next opens Up Next over Car mode; closing it is back in '
      'Car mode, still kept on', (tester) async {
    final app = await _open(tester);
    final next = app.container.read(nowPlayingNextProvider)!;
    await tester.tap(find.bySemanticsLabel('Up next: ${next.title}'));
    await app.settleAll();
    expect(app.location(), '/x/studio/car-mode/up-next');
    expect(find.byType(UpNextSheet), findsOneWidget);
    expect(find.byType(CarModePage), findsOneWidget);

    app.router.pop();
    await app.settleAll();
    expect(app.location(), '/x/studio/car-mode');
    expect(app.screen.asked, [true]);
  });

  testWidgets('nothing queued: "Nothing playing" and Leave', (tester) async {
    final app = await _open(tester, queue: false);
    expect(find.text('Nothing playing'), findsOneWidget);
    expect(find.byType(CarModeTransport), findsNothing);
    await tester.tap(find.bySemanticsLabel('Leave car mode'));
    await app.settleAll();
    expect(app.location(), '/x/studio');
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale, with long names', (
        tester,
      ) async {
        useScreen(tester, size);
        const long = (
          title: 'A song with a rather long title that wraps over lines',
          artist: 'An artist with a long name, and friends',
        );
        await tester.pumpWidget(
          nowPlayingHost(
            StudioCarModeView(
              values: CarModeValues(
                track: _fake(long.title, long.artist),
                next: _fake('The next song, with a long title too', 'Someone'),
                playing: true,
                liked: true,
                position: const Duration(seconds: 84),
              ),
              actions: CarModeActions(
                onLeave: () {},
                onPlayPause: () {},
                onPrevious: () {},
                onNext: () {},
                onLike: () {},
                onUpNext: () {},
              ),
            ),
            size: size,
            textScale: scale,
            overrides: const [],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(long.title), findsOneWidget);
        // Every target at least 48 × 48, all on screen or reachable.
        for (final label in [
          'Leave car mode',
          'Previous track',
          'Pause',
          'Next track',
          'Like',
        ]) {
          final box = tester.getSize(find.bySemanticsLabel(label));
          expect(box.width, greaterThanOrEqualTo(48), reason: label);
          expect(box.height, greaterThanOrEqualTo(48), reason: label);
        }
        final transport = tester.getRect(find.byType(CarModeTransport));
        expect(transport.left, greaterThanOrEqualTo(20));
        expect(transport.right, lessThanOrEqualTo(size.width - 20));
      });
    }
  }
}
