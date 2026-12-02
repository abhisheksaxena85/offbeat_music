// WI-043 device check: crossfade on the real engine (two just_audio
// players behind CrossfadeEngine, under OffbeatAudioHandler) on an
// emulator or phone. Not a unit test and not part of the app;
// `flutter test` does not run it.
//
//   flutter run -d <device> -t test/features/player/device/crossfade_harness.dart
//
// It writes three generated 10 s sine tones (440, 554 and 659 Hz, so each
// song is told apart by ear) to the app's temporary folder and runs, with
// fades of 3 s, sampling both players every 50 ms:
//   fade        song 1 from 6 s before its end: the hand-over (song 2
//               current) about 2.9 s later, both players playing, equal
//               power over the fade (v1² + v2² ≈ 1), then song 1 paused
//               and song 2 at full volume;
//   skip        next 1 s into a fade: song 3 at once, song 1 silent and
//               paused within the 150 ms cut (+ platform latency);
//   pause       pause 1 s into a fade: both players paused, levels held;
//               play: both play on and the fade ends about 2 s later;
//   remove      the incoming song removed 0.5 s into a fade: song 1 current
//               again, back up to full over 150 ms, then (about 2 s left) a
//               fresh fade into song 3 at once;
//   off         crossfade off: song 1 runs into song 2 on one player, the
//               second player never plays (the WI-024 gapless path);
//   album       consecutive tracks of one album with gapless on: no fade.
// Every line goes to the log with the prefix `HARNESS`
// (`adb logcat -s flutter | grep HARNESS`).
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:offbeat_music/features/player/data/audio_session_focus.dart';
import 'package:offbeat_music/features/player/data/channel_source_availability.dart';
import 'package:offbeat_music/features/player/data/crossfade_engine.dart';
import 'package:offbeat_music/features/player/data/just_audio_engine.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:path_provider/path_provider.dart';

import '../support/sine_wav.dart';

void main() => runApp(const MaterialApp(home: _HarnessPage()));

const _fade = Duration(seconds: 3);
const _song = Duration(seconds: 10);

class _HarnessPage extends StatefulWidget {
  const _HarnessPage();

  @override
  State<_HarnessPage> createState() => _HarnessPageState();
}

class _HarnessPageState extends State<_HarnessPage> {
  final _lines = <String>[];

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  void _log(String line) {
    // ignore: avoid_print
    print('HARNESS $line');
    if (mounted) setState(() => _lines.add(line));
  }

  Future<void> _run() async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/wi043');
    await dir.create(recursive: true);
    final songs = <MediaItem>[];
    for (final (i, hz) in [(1, 440.0), (2, 554.37), (3, 659.26)]) {
      final sine = SplitSine(hz: hz, seconds: _song.inSeconds, amplitude: 0.4);
      final file = File('${dir.path}/tone_$i.wav');
      await file.writeAsBytes(wavOf(sine.samples, sine.sampleRate));
      songs.add(
        MediaItem(
          id: 'test:$i',
          title: 'Tone $i',
          duration: _song,
          extras: {
            OffbeatMediaItems.uriKey: Uri.file(file.path).toString(),
            OffbeatMediaItems.albumIdKey: 'test-album',
            OffbeatMediaItems.trackNumberKey: i,
          },
        ),
      );
    }
    List<MediaItem> loose() => [
      for (final s in songs)
        s.copyWith(
          extras: {...s.extras!}..remove(OffbeatMediaItems.albumIdKey),
        ),
    ];
    final results = <String, bool>{};
    for (final MapEntry(key: name, value: check) in {
      'fade': () => _fadeCheck(loose()),
      'skip': () => _skipCheck(loose()),
      'pause': () => _pauseCheck(loose()),
      'remove': () => _removeCheck(loose()),
      'off': () => _offCheck(loose()),
      'album': () => _albumCheck(songs),
    }.entries) {
      _log('--- $name');
      try {
        results[name] = await check();
      } catch (e, s) {
        _log('ERROR $e\n$s');
        results[name] = false;
      }
      _log('${results[name]! ? 'PASS' : 'FAIL'} $name');
    }
    _log(
      '=== ${results.values.where((ok) => ok).length}/${results.length} '
      'passed',
    );
  }

  Future<_Rig> _rig(List<MediaItem> queue, {bool crossfade = true}) async {
    final p1 = AudioPlayer(handleInterruptions: false);
    final p2 = AudioPlayer(handleInterruptions: false);
    final handler = OffbeatAudioHandler(
      JustAudioEngine(player: p1),
      ChannelSourceAvailability(),
      focus: await AudioSessionFocus.configure(),
      preferences: const _Preferences(),
      secondPlayer: CrossfadePlayer(JustAudioEngine(player: p2)),
    );
    await handler.setQueue(queue);
    await handler.setCrossfade(crossfade ? _fade : null);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return _Rig(handler, p1, p2, _log);
  }

  /// Plays song 1 from 6 s before its end; its fade is due ~2.9 s later.
  Future<void> _nearEnd(_Rig r) async {
    await r.handler.seek(_song - const Duration(seconds: 6));
    await r.handler.play();
  }

  Future<bool> _fadeCheck(List<MediaItem> queue) async {
    final r = await _rig(queue);
    try {
      await _nearEnd(r);
      final samples = await r.sample(const Duration(seconds: 7));
      final over = samples.indexWhere((s) => s.index == 1);
      if (over < 0) return r.fail('no hand-over');
      final at = samples[over].t;
      r.log('hand-over at ${at.inMilliseconds} ms (planned ~2900)');
      final both = samples.skip(over).takeWhile((s) => s.p1Playing);
      final power = [
        for (final s in both.where((s) => s.p2Playing))
          s.v1 * s.v1 + s.v2 * s.v2,
      ];
      final low = power.isEmpty ? 0.0 : power.reduce(min);
      final high = power.isEmpty ? 0.0 : power.reduce(max);
      r.log(
        'both playing for ${both.length * 50} ms; v1²+v2² '
        '${low.toStringAsFixed(3)}…${high.toStringAsFixed(3)}',
      );
      final last = samples.last;
      r.log('end: p1 playing ${last.p1Playing} v1 ${last.v1}, v2 ${last.v2}');
      return (at.inMilliseconds - 2900).abs() < 600 &&
          both.length * 50 >= 2600 &&
          low > 0.9 &&
          high < 1.1 &&
          !last.p1Playing &&
          last.v2 == 1 &&
          last.index == 1;
    } finally {
      await r.dispose();
    }
  }

  Future<bool> _skipCheck(List<MediaItem> queue) async {
    final r = await _rig(queue);
    try {
      await _nearEnd(r);
      if (!await r.waitFor((s) => s.index == 1)) return r.fail('no fade');
      await Future<void>.delayed(const Duration(seconds: 1));
      await r.handler.skipToNext();
      final samples = await r.sample(const Duration(milliseconds: 1000));
      final silent = samples.indexWhere((s) => !s.p1Playing);
      r.log('song 1 paused after ${silent * 50} ms (cut 150 ms)');
      final last = samples.last;
      return last.index == 2 &&
          silent >= 0 &&
          silent * 50 <= 500 &&
          last.v1 == 0 &&
          last.v2 == 1 &&
          last.p2Playing;
    } finally {
      await r.dispose();
    }
  }

  Future<bool> _pauseCheck(List<MediaItem> queue) async {
    final r = await _rig(queue);
    try {
      await _nearEnd(r);
      if (!await r.waitFor((s) => s.index == 1)) return r.fail('no fade');
      await Future<void>.delayed(const Duration(seconds: 1));
      await r.handler.pause();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final held = r.now();
      await Future<void>.delayed(const Duration(seconds: 2));
      final still = r.now();
      r.log('paused: $held / after 2 s: $still');
      final heldOk =
          !held.p1Playing &&
          !held.p2Playing &&
          held.v1 == still.v1 &&
          held.v2 == still.v2 &&
          held.v1 > 0 &&
          held.v2 > 0 &&
          held.v2 < 1;
      await r.handler.play();
      final samples = await r.sample(const Duration(seconds: 3));
      final ended = samples.indexWhere((s) => !s.p1Playing);
      r.log('resumed; song 1 paused again after ${ended * 50} ms (~2000)');
      return heldOk &&
          samples.first.p1Playing &&
          ended * 50 > 1400 &&
          ended * 50 < 2700 &&
          samples.last.v2 == 1;
    } finally {
      await r.dispose();
    }
  }

  Future<bool> _removeCheck(List<MediaItem> queue) async {
    final r = await _rig(queue);
    try {
      await _nearEnd(r);
      if (!await r.waitFor((s) => s.index == 1)) return r.fail('no fade');
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await r.handler.removeQueueItemAt(1);
      final back = r.now();
      r.log('after the remove: $back, queue ${r.handler.queue.value.length}');
      // Song 1 comes back to full over the 150 ms ramp; with ~2 s left, the
      // fresh fade into song 3 starts right after it.
      final samples = await r.sample(const Duration(seconds: 4));
      final ramp = samples.takeWhile((s) => s.index == 0).toList();
      final peak = ramp.isEmpty ? 0.0 : ramp.map((s) => s.v1).reduce(max);
      final next = samples.indexWhere((s) => s.index == 1);
      r.log(
        'song 1 current for ${ramp.length * 50} ms, up to '
        '${peak.toStringAsFixed(2)}; fresh fade into song 3 after '
        '${next * 50} ms',
      );
      return back.index == 0 &&
          ramp.every((s) => s.p1Playing) &&
          peak > 0.97 &&
          next >= 0 &&
          r.handler.mediaItem.value?.id == 'test:3' &&
          r.handler.queue.value.length == 2 &&
          !samples.last.p1Playing &&
          samples.last.v2 == 1;
    } finally {
      await r.dispose();
    }
  }

  Future<bool> _offCheck(List<MediaItem> queue) async {
    final r = await _rig(queue, crossfade: false);
    try {
      await _nearEnd(r);
      final samples = await r.sample(const Duration(seconds: 7));
      final p2 = samples.where((s) => s.p2Playing).length;
      final joined = samples.any((s) => s.index == 1 && s.p1Playing);
      r.log('second player playing in $p2 samples; joined on p1: $joined');
      return p2 == 0 && joined && r.p2.audioSource == null;
    } finally {
      await r.dispose();
    }
  }

  Future<bool> _albumCheck(List<MediaItem> album) async {
    final r = await _rig(album);
    try {
      await _nearEnd(r);
      final samples = await r.sample(const Duration(seconds: 7));
      final p2 = samples.where((s) => s.p2Playing).length;
      final joined = samples.any((s) => s.index == 1 && s.p1Playing);
      r.log('second player playing in $p2 samples; gapless on p1: $joined');
      return p2 == 0 && joined;
    } finally {
      await r.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('WI-043 crossfade harness')),
    body: ListView(
      padding: const EdgeInsets.all(12),
      children: [for (final line in _lines) Text(line)],
    ),
  );
}

/// One sample of both players and the handler.
final class _Sample {
  _Sample(this.t, this.index, this.p1Playing, this.p2Playing, this.v1, this.v2);

  final Duration t;
  final int? index;
  final bool p1Playing;
  final bool p2Playing;
  final double v1;
  final double v2;

  @override
  String toString() =>
      'index $index p1 ${p1Playing ? '▶' : '‖'} ${v1.toStringAsFixed(2)} '
      'p2 ${p2Playing ? '▶' : '‖'} ${v2.toStringAsFixed(2)}';
}

final class _Rig {
  _Rig(this.handler, this.p1, this.p2, this._log);

  final OffbeatAudioHandler handler;
  final AudioPlayer p1;
  final AudioPlayer p2;
  final void Function(String) _log;
  final _clock = Stopwatch()..start();

  void log(String line) => _log(line);

  bool fail(String why) {
    _log(why);
    return false;
  }

  _Sample now() => _Sample(
    _clock.elapsed,
    handler.playbackState.value.queueIndex,
    p1.playing,
    p2.playing,
    p1.volume,
    p2.volume,
  );

  /// Samples every 50 ms for [length]; times from the first sample.
  Future<List<_Sample>> sample(Duration length) async {
    final out = <_Sample>[];
    final start = _clock.elapsed;
    while (_clock.elapsed - start < length) {
      final s = now();
      out.add(
        _Sample(s.t - start, s.index, s.p1Playing, s.p2Playing, s.v1, s.v2),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < out.length; i += 10) {
      _log('  ${out[i].t.inMilliseconds} ms ${out[i]}');
    }
    return out;
  }

  Future<bool> waitFor(bool Function(_Sample) test) async {
    final end = _clock.elapsed + const Duration(seconds: 8);
    while (_clock.elapsed < end) {
      if (test(now())) return true;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    return false;
  }

  Future<void> dispose() async {
    await handler.stop();
    await handler.dispose();
  }
}

final class _Preferences implements InterruptionPreferences {
  const _Preferences();

  @override
  bool get resumeAfterCall => false;

  @override
  bool get pauseOnHeadphonesDisconnect => false;
}
