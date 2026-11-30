// BUG-002 device check: the stall watchdog of OffbeatAudioHandler on the
// real engine (just_audio through JustAudioEngine, the Kotlin source check).
// Not a unit test and not part of the app; `flutter test` does not run it.
//
//   flutter run -d <device> -t test/features/player/device/stall_harness.dart \
//     --dart-define=MODE=measure --dart-define=URIS=<content URIs, comma-separated>
//   flutter run -d <device> -t test/features/player/device/stall_harness.dart \
//     --dart-define=MODE=delete --dart-define=URIS=<the queue, comma-separated>
//
// measure  how long present files stay loading or buffering, to choose
//          OffbeatAudioHandler.defaultStallLimit: for each pair of tracks
//          of neighbours in URIS, set the queue (check + load), play, seek four times,
//          then run into the next track (gapless join); every loading /
//          buffering stretch is timed from the state that starts it to the
//          one that ends it. Run it idle and with the device busy.
// delete   plays URIS as a queue from the first item and logs every state,
//          failure and source check with the device clock (ms since the
//          epoch), so deletions made with `adb shell 'date +%s%3N; rm …'`
//          can be lined up with them. Stops after RUN_SECONDS (default 90).
//          With SEEK_AFTER=<s>, seeks to 1.5 s before the end of the
//          current item <s> seconds after play: just_audio stalls when a
//          seek makes it buffer into a next file that was deleted (WI-024).
//
// Every line goes to the log with the prefix `HARNESS`
// (`adb logcat -s flutter | grep HARNESS`). `push_stall_audio.py` (next to
// this file) makes and pushes test tracks and prints their URIs.
import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:offbeat_music/features/player/data/audio_session_focus.dart';
import 'package:offbeat_music/features/player/data/channel_source_availability.dart';
import 'package:offbeat_music/features/player/data/just_audio_engine.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:offbeat_music/features/player/domain/source_availability.dart';

void log(String line) {
  // ignore: avoid_print
  print('HARNESS ${DateTime.now().millisecondsSinceEpoch} $line');
}

const _mode = String.fromEnvironment('MODE', defaultValue: 'measure');
const _uris = String.fromEnvironment('URIS');
const _runSeconds = int.fromEnvironment('RUN_SECONDS', defaultValue: 90);
const _seekAfter = int.fromEnvironment('SEEK_AFTER');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('BUG-002 stall harness'))),
    ),
  );
  unawaited(_run());
}

Future<void> _run() async {
  final uris = [
    for (final text in _uris.split(','))
      if (text.trim().isNotEmpty) Uri.parse(text.trim()),
  ];
  if (uris.length < 2) {
    log('give at least two URIs with --dart-define=URIS=…');
    return;
  }
  log(
    'mode $_mode, ${uris.length} URIs, stall limit '
    '${OffbeatAudioHandler.defaultStallLimit.inMilliseconds} ms',
  );
  try {
    if (_mode == 'delete') {
      await _delete(uris);
    } else {
      await _measure(uris);
    }
  } catch (e, s) {
    log('ERROR $e\n$s');
  }
  log('DONE');
}

MediaItem _item(int n, Uri uri) => MediaItem(
  id: 'test:$n',
  title: uri.pathSegments.last,
  extras: {OffbeatMediaItems.uriKey: uri.toString()},
);

/// A handler on a fresh engine; logs source checks (the watchdog's too).
Future<(OffbeatAudioHandler, JustAudioEngine)> _handler() async {
  final engine = JustAudioEngine();
  final handler = OffbeatAudioHandler(
    engine,
    _LoggedAvailability(ChannelSourceAvailability()),
    focus: await AudioSessionFocus.configure(),
    preferences: const _Preferences(),
  );
  return (handler, engine);
}

/// Times every loading / buffering stretch of [handler].
final class _Stretches {
  _Stretches(OffbeatAudioHandler handler) {
    _sub = handler.playbackState.listen((s) {
      final stuck =
          s.processingState == AudioProcessingState.loading ||
          s.processingState == AudioProcessingState.buffering;
      if (stuck && _clock == null) {
        _clock = Stopwatch()..start();
        _kind = s.processingState.name;
      } else if (!stuck && _clock != null) {
        all.add((_label, _kind, _clock!.elapsedMilliseconds));
        _clock = null;
      }
    });
  }

  late final StreamSubscription<PlaybackState> _sub;
  Stopwatch? _clock;
  String _kind = '';
  String _label = '';
  final all = <(String what, String kind, int ms)>[];

  set label(String value) => _label = value;

  Future<void> close() => _sub.cancel();
}

Future<bool> _until(
  bool Function() ready, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final clock = Stopwatch()..start();
  while (clock.elapsed < timeout) {
    if (ready()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  return ready();
}

Future<void> _measure(List<Uri> uris) async {
  final (handler, engine) = await _handler();
  final stretches = _Stretches(handler);
  final random = Random(2);
  final loads = <int>[];
  bool readyOn(int index) =>
      handler.playbackState.value.processingState ==
          AudioProcessingState.ready &&
      handler.playbackState.value.queueIndex == index;
  try {
    for (var i = 0; i + 1 < uris.length; i++) {
      final name = uris[i].pathSegments.last;
      stretches.label = 'load $name';
      final load = Stopwatch()..start();
      await handler.setQueue([_item(i, uris[i]), _item(i + 1, uris[i + 1])]);
      loads.add(load.elapsedMilliseconds);
      await handler.play();
      if (!await _until(() => readyOn(0))) log('never ready: $name');
      final length = engine.snapshot.duration ?? Duration.zero;
      if (length < const Duration(seconds: 8)) {
        log('$name too short (${length.inMilliseconds} ms); seeks skipped');
      } else {
        for (var k = 0; k < 4; k++) {
          stretches.label = 'seek $name';
          final to = Duration(
            milliseconds: random.nextInt(length.inMilliseconds - 6000),
          );
          await handler.seek(to);
          await Future<void>.delayed(const Duration(milliseconds: 300));
          await _until(() => readyOn(0));
        }
      }
      stretches.label = 'join $name';
      await handler.seek(length - const Duration(milliseconds: 1500));
      final joined = await _until(
        () =>
            readyOn(1) &&
            handler.playbackState.value.position >
                const Duration(milliseconds: 500),
      );
      if (!joined) log('join did not happen: $name');
      await handler.pause();
    }
  } finally {
    await stretches.close();
    await handler.dispose();
  }
  final times = [for (final s in stretches.all) s.$3]..sort();
  for (final s in stretches.all) {
    log('stretch ${s.$2} ${s.$3} ms (${s.$1})');
  }
  final p95 = times.isEmpty ? 0 : times[(times.length * 0.95).floor()];
  log(
    'SUMMARY ${times.length} loading/buffering stretches; '
    'max ${times.lastOrNull ?? 0} ms, p95 $p95 ms, '
    'median ${times.isEmpty ? 0 : times[times.length ~/ 2]} ms; '
    'setQueue (check + load) max ${loads.reduce(max)} ms over '
    '${loads.length}',
  );
}

Future<void> _delete(List<Uri> uris) async {
  final (handler, engine) = await _handler();
  final subs = <StreamSubscription<Object?>>[
    handler.playbackState
        .map((s) => (s.processingState, s.playing, s.queueIndex))
        .distinct()
        .listen(
          (s) => log(
            'state ${s.$1.name} playing ${s.$2} index ${s.$3} '
            '(${handler.mediaItem.value?.title})',
          ),
        ),
    handler.queue.listen((q) => log('queue ${[for (final i in q) i.title]}')),
    handler.failures.listen((f) => log('FAILURE $f')),
  ];
  try {
    await handler.setQueue([
      for (var i = 0; i < uris.length; i++) _item(i, uris[i]),
    ]);
    await handler.play();
    final ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = handler.playbackState.value;
      log(
        'tick ${handler.mediaItem.value?.title} '
        '${s.position.inMilliseconds} ms ${s.processingState.name}',
      );
    });
    if (_seekAfter > 0) {
      await Future<void>.delayed(const Duration(seconds: _seekAfter));
      final length = engine.snapshot.duration ?? Duration.zero;
      final to = length - const Duration(milliseconds: 1500);
      log(
        'SEEK to ${to.inMilliseconds} ms of ${handler.mediaItem.value?.title}',
      );
      unawaited(handler.seek(to).then((_) => log('SEEK completed')));
    }
    await Future<void>.delayed(
      const Duration(seconds: _runSeconds - _seekAfter),
    );
    ticker.cancel();
  } finally {
    for (final s in subs) {
      await s.cancel();
    }
    await handler.dispose();
  }
}

final class _LoggedAvailability implements SourceAvailability {
  _LoggedAvailability(this._inner);

  final SourceAvailability _inner;

  @override
  Future<List<bool>> canOpen(List<Uri> sources) async {
    final clock = Stopwatch()..start();
    log('CHECK ${sources.length} sources');
    final answer = await _inner.canOpen(sources);
    log(
      'CHECKED in ${clock.elapsedMilliseconds} ms: '
      '${answer.where((ok) => !ok).length} gone',
    );
    return answer;
  }
}

/// The settings' defaults (both on).
class _Preferences implements InterruptionPreferences {
  const _Preferences();

  @override
  bool get resumeAfterCall => true;

  @override
  bool get pauseOnHeadphonesDisconnect => true;
}
