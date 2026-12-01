// Studio's Now Playing (B-S30, WI-036 session 3) in the app on fakes: the
// quality and output chips, the waveform seek's plain-bar fallback, the
// lyric line, the tools row (no Visualizer, ADR-008), the links, and the
// layout at two sizes × two text scales. Fictional tracks and lyrics.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/placeholder_pages.dart';
import 'package:offbeat_music/design/components/music/seek_bar.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_quality.dart';
import 'package:offbeat_music/features/player/domain/audio_output.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_parts.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_now_playing_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../../../design/components/controls/harness.dart';
import '../../../library/data/seeded_library.dart';
import '../now_playing_app.dart';
import '../now_playing_support.dart';

void main() {
  Future<NowPlayingApp> openApp(
    WidgetTester tester, {
    Map<int, String> lyrics = const {},
    Size size = artboardPhone,
  }) async {
    useScreen(tester, size);
    final app = await NowPlayingApp.launch(tester, AppMode.studio);
    for (final MapEntry(:key, :value) in lyrics.entries) {
      app.app.source.lyricsText[seedTrackId(0, key)] = value;
    }
    await app.open();
    return app;
  }

  testWidgets('chips under the title, the seek band 56 below it, the lyric '
      'line and the four tools under the transport', (tester) async {
    await openApp(tester);
    expect(find.byType(StudioNowPlayingView), findsOneWidget);
    final title = tester.getRect(find.byType(NowPlayingTitleBlock));

    final output = find.byKey(const ValueKey('StudioNowPlayingChips.output'));
    final pill = find.descendant(
      of: output,
      matching: find.byType(AnimatedContainer),
    );
    expect(tester.getSize(pill).height, 28);
    expect(tester.getCenter(pill).dy, title.bottom + 10 + 16);
    expect(tester.getSize(output).height, greaterThanOrEqualTo(48));
    expect(find.text('Phone speaker'), findsOneWidget);
    // The seeded files are FLAC with no bit depth read.
    expect(find.text('FLAC'), findsOneWidget);

    final seek = tester.getRect(find.byType(OffbeatSeekBar));
    expect(seek.top + OffbeatSeekBar.waveformOverhang, title.bottom + 56);
    expect(
      tester.widget<OffbeatSeekBar>(find.byType(OffbeatSeekBar)).isWaveform,
      isTrue,
    );

    final transport = tester.getRect(find.byType(NowPlayingTransport));
    expect(transport.top, seek.bottom + 20);
    final line = tester.getRect(find.byType(StudioLyricLine));
    expect(line.top, transport.bottom + 18);
    expect(line.height, 52);
    expect(line.width, 350);
    final tools = find.byType(StudioTool);
    expect(tools, findsNWidgets(4));
    expect(tester.getRect(tools.first).top, line.bottom + 12);
    for (final label in ['Up next', 'Output', 'Timer', 'Equalizer']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Visualizer'), findsNothing, reason: 'ADR-008');
  });

  testWidgets('the seek shows the plain bar until the waveform is made, '
      'then the waveform; nothing moves', (tester) async {
    useScreen(tester, artboardPhone);
    final app = await NowPlayingApp.launch(tester, AppMode.studio);
    app.waveforms.hold = Completer<void>();
    await app.open();
    OffbeatSeekBar bar() =>
        tester.widget<OffbeatSeekBar>(find.byType(OffbeatSeekBar));
    expect(bar().waveform, isNull, reason: 'still being made');
    final before = tester.getRect(find.byType(OffbeatSeekBar));
    final transport = tester.getRect(find.byType(NowPlayingTransport));

    app.waveforms.hold!.complete();
    await app.settleAll();
    expect(bar().waveform, hasLength(280));
    expect(tester.getRect(find.byType(OffbeatSeekBar)), before);
    expect(tester.getRect(find.byType(NowPlayingTransport)), transport);
    expect(app.waveforms.asked, [Uri.parse(seedTrack(0, 0).uri)]);
  });

  testWidgets('a track that cannot be decoded keeps the plain bar', (
    tester,
  ) async {
    useScreen(tester, artboardPhone);
    final app = await NowPlayingApp.launch(tester, AppMode.studio);
    app.waveforms.fail = true;
    await app.open();
    expect(
      tester.widget<OffbeatSeekBar>(find.byType(OffbeatSeekBar)).waveform,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the output chip follows the phone: speaker, then a Bluetooth '
      'device by its name, then wired headphones', (tester) async {
    final app = await openApp(tester);
    expect(find.text('Phone speaker'), findsOneWidget);

    app.outputs.set(const [
      AudioOutput.speaker,
      AudioOutput(AudioOutputKind.bluetooth, name: 'Studio Buds'),
    ]);
    await app.settleAll();
    expect(find.text('Studio Buds'), findsOneWidget);
    expect(find.bySemanticsLabel('Output: Studio Buds'), findsOneWidget);

    app.outputs.set(const [
      AudioOutput.speaker,
      AudioOutput(AudioOutputKind.wired),
    ]);
    await app.settleAll();
    expect(find.text('Headphones'), findsOneWidget);
  });

  testWidgets('the lyric line follows synced lyrics', (tester) async {
    final app = await openApp(
      tester,
      lyrics: {0: '[00:00.50]First words\n[00:30]Words at half a minute'},
    );
    expect(find.text('First words'), findsOneWidget);
    await app.app.handler.seek(const Duration(seconds: 40));
    await app.settleAll();
    expect(find.text('Words at half a minute'), findsOneWidget);
    expect(find.bySemanticsLabel('Open lyrics'), findsOneWidget);
  });

  testWidgets('no lyrics: "No lyrics for this song"', (tester) async {
    await openApp(tester);
    expect(find.text('No lyrics for this song'), findsOneWidget);
  });

  testWidgets('chips, lyric line and tools open their screens', (tester) async {
    final id = seedTrackId(0, 0).value;
    final app = await openApp(tester);
    Future<void> tapThenBack(Finder finder, String location) async {
      await tester.tap(finder);
      await app.settleAll();
      expect(app.location(), location);
      app.router.pop();
      await app.settleAll();
      expect(app.location(), '/x/home/now-playing');
    }

    await tapThenBack(
      find.byKey(const ValueKey('StudioNowPlayingChips.quality')),
      '/x/home/now-playing/track/$id/info',
    );
    await tapThenBack(
      find.byKey(const ValueKey('StudioNowPlayingChips.output')),
      '/x/home/now-playing/output',
    );
    await tapThenBack(
      find.byType(StudioLyricLine),
      '/x/home/now-playing/lyrics',
    );
    await tapThenBack(
      find.widgetWithText(StudioTool, 'Up next'),
      '/x/home/now-playing/up-next',
    );
    await tapThenBack(
      find.widgetWithText(StudioTool, 'Output'),
      '/x/home/now-playing/output',
    );
    await tapThenBack(
      find.widgetWithText(StudioTool, 'Timer'),
      '/x/home/now-playing/sleep-timer',
    );

    await tester.tap(find.widgetWithText(StudioTool, 'Equalizer'));
    await app.settleAll();
    expect(app.location(), '/x/home/equalizer');
    expect(
      find.byWidgetPredicate(
        (w) => w is RoutePlaceholderPage && w.screen == 'S-50 Equalizer',
      ),
      findsOneWidget,
    );
  });

  test('the quality chip\'s words', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    String label(AudioQuality q, [int? rate]) =>
        StudioNowPlayingChips.qualityLabel(
          l10n,
          NowPlayingQuality(q, sampleRate: rate),
        );
    expect(
      label(const AudioQuality(AudioFormat.flac, bitDepth: 24), 96000),
      'FLAC 24-bit / 96 kHz',
    );
    expect(
      label(const AudioQuality(AudioFormat.mp3, kbps: 320), 44100),
      'MP3 320 kbps / 44.1 kHz',
    );
    expect(label(const AudioQuality(AudioFormat.flac)), 'FLAC');
    expect(
      StudioNowPlayingChips.outputLabel(
        l10n,
        const AudioOutput(AudioOutputKind.usb),
      ),
      'USB audio',
    );
    expect(
      StudioNowPlayingChips.outputLabel(
        l10n,
        const AudioOutput(AudioOutputKind.bluetooth),
      ),
      'Bluetooth',
    );
    expect(
      StudioNowPlayingChips.outputLabel(
        l10n,
        const AudioOutput(AudioOutputKind.other),
      ),
      'Other output',
    );
  });

  for (final size in screenSizes) {
    for (final scale in textScales) {
      testWidgets('lays out at ${size.width.round()} × '
          '${size.height.round()}, text × $scale, and scrolls to the tools', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openApp(tester, size: size);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byType(StudioTool).first,
          100,
          scrollable: find
              .descendant(
                of: find.byType(NowPlayingSkeleton),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.byType(StudioTool).first.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
