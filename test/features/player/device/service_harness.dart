// WI-024 device check of the background service: starts audio exactly as
// lib/main.dart does (startOffbeatAudio with the app's AudioServiceConfig),
// queues two 30 s halves of a quiet 440 Hz tone with generated artwork,
// repeat all, and plays. Not a unit test and not part of the app; `flutter
// test` does not run it.
//
//   flutter run -d <device> -t test/features/player/device/service_harness.dart
//
// Then drive it from outside and read the results:
//   adb shell dumpsys media_session          session state, metadata, actions
//   adb shell dumpsys notification --noredact the notification (channel, icon)
//   adb shell input keyevent KEYCODE_MEDIA_PAUSE / _PLAY / _NEXT / _PREVIOUS
//   adb shell input keyevent KEYCODE_SLEEP    screen off (playback continues)
//   adb emu gsm call 5551234 / gsm cancel     a call (pause and resume)
// Every state change goes to the log with the prefix `HARNESS`, and every
// 10 s the position (`adb logcat -s flutter | grep HARNESS`).
//
// Gapless listening check (WI-024 AC3): the tone is one continuous wave cut
// at a peak 30 s in, and the end runs back into the start without a step
// (repeat all), so a click, gap or thump at 0:30 or at the wrap is a fault.
// Make it louder with --dart-define=TONE_AMPLITUDE=0.3 (default 0.03, 1.0 is
// full scale) and listen on headphones.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:offbeat_music/features/player/data/audio_startup.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';
import 'package:path_provider/path_provider.dart';

import '../support/sine_wav.dart';

void log(String line) {
  // ignore: avoid_print
  print('HARNESS ${DateTime.now().toIso8601String().substring(11, 19)} $line');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final strings = AppLocalizationsEn();
  final handler = await startOffbeatAudio(
    preferences: const _Preferences(),
    config: offbeatAudioServiceConfig(
      channelName: strings.playbackChannelName,
      channelDescription: strings.playbackChannelDescription,
    ),
  );
  runApp(_ServiceHarness(handler));
}

class _ServiceHarness extends StatefulWidget {
  const _ServiceHarness(this.handler);

  final OffbeatAudioHandler handler;

  @override
  State<_ServiceHarness> createState() => _ServiceHarnessState();
}

class _ServiceHarnessState extends State<_ServiceHarness> {
  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _ticker;
  String _state = 'starting';

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final handler = widget.handler;
    _subscriptions.addAll([
      handler.playbackState
          .map((s) => (s.processingState, s.playing, s.queueIndex))
          .distinct()
          .listen((s) {
            log('state ${s.$1.name} playing ${s.$2} index ${s.$3}');
            if (mounted) {
              setState(() => _state = '${s.$1.name} / playing ${s.$2}');
            }
          }),
      handler.mediaItem.listen((item) => log('item ${item?.title}')),
      handler.failures.listen((f) => log('failure $f')),
    ]);
    final items = await _writeQueue();
    await handler.setRepeatMode(AudioServiceRepeatMode.all);
    await handler.setQueue(items);
    await handler.play();
    _ticker = Timer.periodic(const Duration(seconds: 10), (_) {
      final s = handler.playbackState.value;
      log(
        'tick playing ${s.playing} index ${s.queueIndex} '
        'at ${s.position.inSeconds} s',
      );
    });
  }

  /// Two halves of a 60 s tone (quiet by default, see TONE_AMPLITUDE) and
  /// one picture.
  Future<List<MediaItem>> _writeQueue() async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/wi024svc');
    await dir.create(recursive: true);
    final amplitude = double.tryParse(
      const String.fromEnvironment('TONE_AMPLITUDE'),
    );
    final sine = SplitSine(
      seconds: 60,
      amplitude: amplitude == null || amplitude <= 0 || amplitude > 1
          ? 0.03
          : amplitude,
    );
    log('tone amplitude ${sine.amplitude}, join at ${sine.firstLength}');
    final a = File('${dir.path}/tone_a.wav');
    final b = File('${dir.path}/tone_b.wav');
    await a.writeAsBytes(sine.firstWav);
    await b.writeAsBytes(sine.secondWav);

    final art = File('${dir.path}/art.png');
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawRect(
        const Rect.fromLTWH(0, 0, 512, 512),
        Paint()..color = const Color(0xFF7A5A00),
      )
      ..drawCircle(
        const Offset(300, 256),
        150,
        Paint()..color = const Color(0xFFF2C14E),
      );
    final image = await recorder.endRecording().toImage(512, 512);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    await art.writeAsBytes(png!.buffer.asUint8List());

    MediaItem item(String id, String title, File file, Duration length) =>
        MediaItem(
          id: id,
          title: title,
          artist: 'Test Tone',
          album: 'WI-024 Harness',
          duration: length,
          artUri: Uri.file(art.path),
          extras: {OffbeatMediaItems.uriKey: Uri.file(file.path).toString()},
        );
    return [
      item('test:a', 'Tone, first half', a, sine.firstLength),
      item('test:b', 'Tone, second half', b, sine.secondLength),
    ];
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(title: const Text('WI-024 service harness')),
      body: Center(child: Text(_state)),
    ),
  );
}

/// The settings' defaults (both on).
class _Preferences implements InterruptionPreferences {
  const _Preferences();

  @override
  bool get resumeAfterCall => true;

  @override
  bool get pauseOnHeadphonesDisconnect => true;
}
