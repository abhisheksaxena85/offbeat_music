// WI-024 device check: runs the real engine (just_audio, through
// JustAudioEngine) under OffbeatAudioHandler on an emulator or phone and
// prints what happened. Not a unit test and not part of the app;
// `flutter test` does not run it.
//
//   flutter run -d <device> -t test/features/player/device/playback_harness.dart
//
// It writes generated test audio to the app's temporary folder (a 440 Hz
// sine cut in two WAV files, see ../support/sine_wav.dart) and runs:
//   gapless   the two halves as a queue; listen for a click at the join
//             (1.5 s into the wave). Passes when item 0 runs into item 1
//             with no state but ready + playing between them. The position
//             samples across the join are logged for information only:
//             just_audio's Dart position is an estimate, and the index
//             change reaches Dart 100-400 ms late on the emulator. ExoPlayer
//             keeps one AudioTrack across the join (`adb logcat -s
//             AudioTrack`: no stop / new track between the items);
//   missing   a missing file in the middle, at the start, and only missing
//             files: left out when the queue is set (SourceCheckPlugin; just_audio
//             0.10.6 never finishes loading a playlist with a missing file
//             after the first item, WI-024 log, session 2); and a file deleted
//             after the queue was set (just_audio stalls on it with no error,
//             WI-024 log; BUG-002: the handler's stall watchdog checks the
//             queue again after OffbeatAudioHandler.defaultStallLimit and
//             leaves the file out). Loads time out after 8 s;
//   check     how long the check takes for 1000 content URIs: pass real
//             ones with --dart-define=CHECK_URIS=<comma-separated> (they are
//             repeated up to 1000), e.g. from
//             `adb shell content query --uri content://media/external/audio/media --projection _id`;
//   shuffle   a queue loaded with shuffle on starts its order at the start
//             item; turning shuffle on keeps the current item first;
//   repeat    repeat one plays the item again;
//   edits     WI-025 queue edits on a playing queue, shuffle off and on:
//             play next, add to queue, move in Up Next, remove, clear. Each
//             edit must leave playback ready and playing (no reload), and
//             at the end of the current item ExoPlayer itself must move to
//             the item Up Next shows first (so the platform follows the
//             play order the engine gives it on insert, move and reshuffle);
//   call      with --dart-define=CALL_TEST=true only: plays and waits up to
//             60 s for a call (`adb emu gsm call 5551234`, then
//             `adb emu gsm cancel 5551234`); passes when the call pauses
//             playback and its end resumes it (audio_session focus, WI-024).
// Every line goes to the log with the prefix `HARNESS`
// (`adb logcat -s flutter | grep HARNESS`). "Run again" repeats it.
//
// The audio service, notification and lock screen are not involved here
// (AudioService.init comes with the Android wiring).
import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:offbeat_music/features/player/data/audio_session_focus.dart';
import 'package:offbeat_music/features/player/data/channel_source_availability.dart';
import 'package:offbeat_music/features/player/data/just_audio_engine.dart';
import 'package:offbeat_music/features/player/data/media_items.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/playback_failure.dart';
import 'package:offbeat_music/features/player/domain/audio_focus.dart';
import 'package:offbeat_music/features/player/domain/transport_rules.dart';
import 'package:path_provider/path_provider.dart';

import '../support/sine_wav.dart';

void main() => runApp(const _HarnessApp());

class _HarnessApp extends StatelessWidget {
  const _HarnessApp();

  @override
  Widget build(BuildContext context) => const MaterialApp(home: _HarnessPage());
}

class _HarnessPage extends StatefulWidget {
  const _HarnessPage();

  @override
  State<_HarnessPage> createState() => _HarnessPageState();
}

class _HarnessPageState extends State<_HarnessPage> {
  final _lines = <String>[];
  bool _running = false;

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
    if (_running) return;
    setState(() {
      _running = true;
      _lines.clear();
    });
    try {
      final files = await _Files.write();
      final results = <String, bool>{};
      for (final MapEntry(key: name, value: check) in {
        'gapless': _gapless,
        'missing in the middle': _missingMiddle,
        'missing at the start': _missingStart,
        'only missing files': _onlyMissing,
        'deleted after the queue was set': _deletedLater,
        'check 1000 content URIs': _checkSpeed,
        'shuffle starts at the start item': _shuffle,
        'repeat one': _repeatOne,
        'queue edits (WI-025)': _queueEdits,
        if (const bool.fromEnvironment('CALL_TEST'))
          'call pauses and resumes': _call,
      }.entries) {
        _log('--- $name');
        try {
          results[name] = await check(files);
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
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  /// A handler on a fresh engine, logging its states and failures.
  Future<_Session> _session() async {
    final handler = OffbeatAudioHandler(
      JustAudioEngine(),
      ChannelSourceAvailability(),
      focus: await AudioSessionFocus.configure(),
      preferences: const _Preferences(),
    );
    final session = _Session(handler);
    final started = DateTime.now();
    session.subscriptions.add(
      handler.playbackState
          .map((s) => (s.processingState, s.playing, s.queueIndex))
          .distinct()
          .listen(session.states.add),
    );
    String ms() =>
        '${DateTime.now().difference(started).inMilliseconds}'.padLeft(5);
    session.subscriptions.addAll([
      handler.playbackState
          .map((s) => (s.processingState, s.playing, s.queueIndex))
          .distinct()
          .listen(
            (s) => _log(
              '${ms()} ms state ${s.$1.name} '
              'playing ${s.$2} index ${s.$3}',
            ),
          ),
      handler.failures.listen((f) {
        session.failures.add(f);
        _log('${ms()} ms failure $f');
      }),
    ]);
    return session;
  }

  Future<bool> _gapless(_Files files) async {
    final s = await _session();
    try {
      await s.handler.setQueue([files.first, files.second]);
      await s.handler.play();
      await s.handler.seek(files.sine.firstLength - const Duration(seconds: 1));
      final samples = <(Duration wall, int index, Duration position)>[];
      final clock = Stopwatch()..start();
      final done = Completer<void>();
      final timer = Timer.periodic(const Duration(milliseconds: 5), (_) {
        final state = s.handler.playbackState.value;
        final index = state.queueIndex ?? -1;
        samples.add((clock.elapsed, index, state.position));
        if ((index == 1 && state.position > const Duration(seconds: 1)) ||
            clock.elapsed > const Duration(seconds: 6)) {
          if (!done.isCompleted) done.complete();
        }
      });
      await done.future;
      timer.cancel();

      final firstLength = files.sine.firstLength;
      Duration timeline(int index, Duration position) =>
          index == 1 ? firstLength + position : position;
      final join = samples.indexWhere((x) => x.$2 == 1);
      if (join <= 0) {
        _log('never reached the second item');
        return false;
      }
      var worst = Duration.zero;
      for (var i = join - 3; i <= join + 3 && i < samples.length; i++) {
        if (i <= 0) continue;
        final (w0, i0, p0) = samples[i - 1];
        final (w1, i1, p1) = samples[i];
        final drift = (timeline(i1, p1) - timeline(i0, p0)) - (w1 - w0);
        if (drift.abs() > worst) worst = drift.abs();
        _log(
          'sample ${i - join}: index $i1 at ${p1.inMilliseconds} ms, '
          'timeline step ${(timeline(i1, p1) - timeline(i0, p0)).inMilliseconds} ms, '
          'wall step ${(w1 - w0).inMilliseconds} ms',
        );
      }
      _log(
        'information only: largest difference between timeline and wall '
        'clock at the join ${worst.inMilliseconds} ms (Dart-side estimate)',
      );
      // From the last state on item 0 to the first on item 1: only ready +
      // playing, i.e. no stop, rebuffer or reload at the join.
      final lastOnFirst = s.states.lastIndexWhere((x) => x.$3 == 0);
      final firstOnSecond = s.states.indexWhere((x) => x.$3 == 1);
      if (lastOnFirst < 0 || firstOnSecond <= lastOnFirst) return false;
      final across = s.states.sublist(lastOnFirst, firstOnSecond + 1);
      _log(
        'states across the join: '
        '${[for (final x in across) '${x.$1.name}/${x.$2}/${x.$3}']}',
      );
      return s.failures.isEmpty &&
          across.every((x) => x.$1 == AudioProcessingState.ready && x.$2);
    } finally {
      await s.close();
    }
  }

  Future<bool> _missingMiddle(_Files files) async {
    final s = await _session();
    try {
      if (!await s.load([files.first, files.missing, files.second])) {
        return false;
      }
      _log('queue: ${[for (final i in s.handler.queue.value) i.id]}');
      await s.handler.play();
      await s.handler.seek(
        files.sine.firstLength - const Duration(milliseconds: 500),
      );
      final ok = await s.waitFor(
        (h) =>
            h.playbackState.value.queueIndex == 1 &&
            h.mediaItem.value?.id == files.second.id &&
            h.playbackState.value.playing &&
            h.playbackState.value.processingState == AudioProcessingState.ready,
        const Duration(seconds: 6),
      );
      return ok &&
          s.handler.queue.value.length == 2 &&
          s.failures.length == 1 &&
          s.failures.single.index == 1 &&
          s.failures.single.cause == PlaybackFailureCause.notOpenable &&
          s.failures.single.skipped;
    } finally {
      await s.close();
    }
  }

  Future<bool> _missingStart(_Files files) async {
    final s = await _session();
    try {
      if (!await s.load([files.missing, files.first])) return false;
      _log(
        'after load: ${s.handler.mediaItem.value?.id}, '
        'playing ${s.handler.playbackState.value.playing}',
      );
      await s.handler.play();
      final plays = await s.waitFor(
        (h) =>
            h.playbackState.value.playing &&
            h.playbackState.value.processingState ==
                AudioProcessingState.ready &&
            h.playbackState.value.position > const Duration(milliseconds: 300),
        const Duration(seconds: 4),
      );
      return plays &&
          s.handler.mediaItem.value?.id == files.first.id &&
          s.failures.length == 1 &&
          s.failures.single.index == 0;
    } finally {
      await s.close();
    }
  }

  Future<bool> _onlyMissing(_Files files) async {
    final s = await _session();
    try {
      await s.handler.setRepeatMode(AudioServiceRepeatMode.all);
      if (!await s.load([files.missing, files.missing2])) return false;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await s.handler.play();
      _log(
        'failures: ${s.failures.length}, '
        'state ${s.handler.playbackState.value.processingState.name}',
      );
      return s.failures.length == 2 &&
          s.failures.every((f) => !f.skipped) &&
          s.handler.queue.value.isEmpty &&
          s.handler.playbackState.value.processingState ==
              AudioProcessingState.error &&
          !s.handler.playbackState.value.playing;
    } finally {
      await s.close();
    }
  }

  Future<bool> _deletedLater(_Files files) async {
    final s = await _session();
    final doomed = await files.copyToDelete();
    try {
      if (!await s.load([files.first, doomed, files.second])) return false;
      await File.fromUri(
        Uri.parse(doomed.extras![OffbeatMediaItems.uriKey] as String),
      ).delete();
      _log('deleted ${doomed.id} after the queue was set');
      await s.handler.play();
      // just_audio stalls once it prepares the deleted next item (WI-024
      // log), and this seek may never complete; the stall watchdog (BUG-002)
      // leaves the item out after the stall limit.
      final clock = Stopwatch()..start();
      try {
        await s.handler
            .seek(files.sine.firstLength - const Duration(milliseconds: 500))
            .timeout(const Duration(seconds: 5));
      } on TimeoutException {
        _log('seek did not complete in 5 s');
      }
      final reached = await s.waitFor(
        (h) =>
            h.mediaItem.value?.id == files.second.id &&
            h.playbackState.value.playing &&
            h.playbackState.value.processingState == AudioProcessingState.ready,
        const Duration(seconds: 15),
      );
      _log(
        'now: ${s.handler.mediaItem.value?.id} '
        '${s.handler.playbackState.value.processingState.name} '
        '${clock.elapsedMilliseconds} ms after the seek, '
        'failures ${s.failures}',
      );
      // Reported once, by the watchdog (notOpenable) or, when just_audio
      // does report it, by the error skip (playbackError).
      return reached &&
          s.failures.length == 1 &&
          s.failures.single.item.id == doomed.id;
    } finally {
      await s.close();
    }
  }

  Future<bool> _checkSpeed(_Files files) async {
    List<Uri> urisFrom(String given) => [
      for (final text in given.split(','))
        if (text.trim().isNotEmpty) Uri.parse(text.trim()),
    ];
    final real = urisFrom(const String.fromEnvironment('CHECK_URIS'));
    final goneFiles = urisFrom(const String.fromEnvironment('CHECK_GONE'));
    if (real.isEmpty) {
      _log('no CHECK_URIS given; skipped');
      return false;
    }
    final uris = [for (var i = 0; i < 1000; i++) real[i % real.length]];
    final noRow = Uri.parse('content://media/external/audio/media/987654321');
    final availability = ChannelSourceAvailability();
    final mixed = await availability.canOpen([
      real.first,
      noRow,
      ...goneFiles,
      Uri.file('${files.dir.path}/sine_a.wav'),
      Uri.file('${files.dir.path}/does_not_exist.wav'),
    ]);
    _log(
      'real, deleted row, ${goneFiles.length} row(s) whose file was removed, '
      'file, missing file: $mixed',
    );
    final times = <int>[];
    late List<bool> answers;
    for (var run = 0; run < 3; run++) {
      final clock = Stopwatch()..start();
      answers = await availability.canOpen(uris);
      times.add(clock.elapsedMilliseconds);
    }
    final distinct = uris.toSet().length;
    _log(
      '${uris.length} URIs ($distinct distinct): '
      '${answers.where((a) => a).length} openable; ${times.join(' / ')} ms '
      '(3 runs)',
    );
    final expectedMixed = [
      true,
      false,
      for (final _ in goneFiles) false,
      true,
      false,
    ];
    return mixed.join() == expectedMixed.join() &&
        answers.where((a) => !a).length ==
            uris.where(goneFiles.contains).length;
  }

  Future<bool> _shuffle(_Files files) async {
    final engine = JustAudioEngine();
    final handler = OffbeatAudioHandler(
      engine,
      ChannelSourceAvailability(),
      focus: await AudioSessionFocus.configure(),
      preferences: const _Preferences(),
    );
    try {
      final six = [for (var i = 0; i < 6; i++) files.copyOfFirst(i)];
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      var ok = true;
      for (final start in [0, 3, 5]) {
        await handler.setQueue(six, startIndex: start);
        final order = engine.playOrder;
        _log('loaded at $start with shuffle on: play order $order');
        ok &= order.first == start && order.toSet().length == 6;
      }
      await handler.setShuffleMode(AudioServiceShuffleMode.none);
      await handler.skipToQueueItem(2);
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      _log('shuffle turned on at 2: play order ${engine.playOrder}');
      ok &= engine.playOrder.first == 2;
      return ok;
    } finally {
      await handler.dispose();
    }
  }

  Future<bool> _queueEdits(_Files files) async {
    final s = await _session();
    try {
      final h = s.handler;
      String current() => h.mediaItem.value?.id ?? '-';
      List<String> upNext() {
        final index = h.playbackState.value.queueIndex;
        if (index == null) return const [];
        return [
          for (final i in TransportRules.upNextIn(
            h.playOrder,
            index,
            wrap:
                h.playbackState.value.repeatMode == AudioServiceRepeatMode.all,
          ))
            h.queue.value[i].id,
        ];
      }

      var ok = true;
      void expectThat(bool holds, String what) {
        _log('${holds ? 'ok  ' : 'BAD '} $what');
        ok &= holds;
      }

      /// Runs [edit]; playback must stay ready and playing throughout.
      Future<void> edit(String name, Future<void> Function() edit) async {
        final from = s.states.length;
        final clock = Stopwatch()..start();
        await edit();
        await Future<void>.delayed(const Duration(milliseconds: 150));
        final during = s.states.sublist(from);
        final state = h.playbackState.value;
        expectThat(
          during.every((x) => x.$1 == AudioProcessingState.ready && x.$2) &&
              state.playing &&
              state.processingState == AudioProcessingState.ready,
          '$name in ${clock.elapsedMilliseconds} ms, still playing '
          '(states ${[for (final x in during) '${x.$1.name}/${x.$2}/${x.$3}']})',
        );
        _log('  queue ${[for (final i in h.queue.value) i.id]}');
        _log('  current ${current()}, up next ${upNext()}');
      }

      /// Lets the current item play to its end; the item ExoPlayer moves to
      /// must be what Up Next showed first.
      Future<void> naturalNext() async {
        final expected = upNext().firstOrNull;
        final before = current();
        await h.seek(
          files.sine.firstLength - const Duration(milliseconds: 300),
        );
        await s.waitFor((h) => current() != before, const Duration(seconds: 3));
        expectThat(
          current() == expected,
          'at the end of $before ExoPlayer moved to ${current()} '
          '(Up Next showed $expected)',
        );
      }

      await h.setQueue([for (var i = 0; i < 6; i++) files.copyOfFirst(i)]);
      await h.play();
      await s.waitFor(
        (h) =>
            h.playbackState.value.processingState == AudioProcessingState.ready,
        const Duration(seconds: 3),
      );

      await edit(
        'play next (shuffle off)',
        () => h.playNext([files.copyOfFirst(10)]),
      );
      expectThat(upNext().first == 'test:a10', 'a10 is next');
      await naturalNext();
      await edit(
        'add to queue (shuffle off)',
        () => h.addToQueue([files.copyOfFirst(11)]),
      );
      expectThat(h.queue.value.last.id == 'test:a11', 'a11 is last');
      await edit(
        'move in Up Next (shuffle off)',
        () => h.moveUpNext(upNext().length - 1, 0),
      );
      expectThat(upNext().first == 'test:a11', 'a11 moved to next');
      await naturalNext();

      await h.setShuffleMode(AudioServiceShuffleMode.all);
      _log('shuffle on: order ${h.playOrder}, up next ${upNext()}');
      // Turning shuffle on (WI-024) must reach the platform too.
      await naturalNext();
      await edit(
        'play next (shuffle on)',
        () => h.playNext([files.copyOfFirst(12)]),
      );
      expectThat(upNext().first == 'test:a12', 'a12 is next');
      await naturalNext();
      final last = upNext().last;
      await edit(
        'move in Up Next (shuffle on)',
        () => h.moveUpNext(upNext().length - 1, 0),
      );
      expectThat(upNext().first == last, '$last moved to next');
      await naturalNext();
      await edit(
        'add to queue (shuffle on)',
        () => h.addToQueue([files.copyOfFirst(13)]),
      );
      expectThat(upNext().last == 'test:a13', 'a13 plays last');
      final second = upNext()[1];
      final removing = h.queue.value.indexWhere((i) => i.id == upNext().first);
      await edit(
        'remove the next item (shuffle on)',
        () => h.removeQueueItemAt(removing),
      );
      expectThat(upNext().first == second, '$second is next');
      await naturalNext();
      await edit('clear Up Next', h.clearUpNext);
      expectThat(
        h.queue.value.length == 1 && upNext().isEmpty,
        'only the current item left',
      );
      expectThat(s.failures.isEmpty, 'no failures');
      return ok;
    } finally {
      await s.close();
    }
  }

  Future<bool> _repeatOne(_Files files) async {
    final s = await _session();
    try {
      await s.handler.setRepeatMode(AudioServiceRepeatMode.one);
      await s.handler.setQueue([files.second, files.first]);
      await s.handler.play();
      await s.handler.seek(
        files.sine.secondLength - const Duration(milliseconds: 400),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final again = await s.waitFor(
        (h) =>
            h.playbackState.value.queueIndex == 0 &&
            h.playbackState.value.position < const Duration(milliseconds: 600),
        const Duration(seconds: 3),
      );
      _log(
        'index ${s.handler.playbackState.value.queueIndex} at '
        '${s.handler.playbackState.value.position.inMilliseconds} ms',
      );
      return again && s.failures.isEmpty;
    } finally {
      await s.close();
    }
  }

  Future<bool> _call(_Files files) async {
    final s = await _session();
    try {
      await s.handler.setRepeatMode(AudioServiceRepeatMode.one);
      if (!await s.load([files.first])) return false;
      await s.handler.play();
      _log('playing; waiting for a call (adb emu gsm call 5551234)');
      final paused = await s.waitFor(
        (h) => !h.playbackState.value.playing,
        const Duration(seconds: 60),
      );
      _log('paused: $paused; waiting for the call to end');
      final resumed = await s.waitFor(
        (h) => h.playbackState.value.playing,
        const Duration(seconds: 60),
      );
      _log('resumed: $resumed');
      return paused && resumed;
    } finally {
      await s.close();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('WI-024 playback harness'),
      actions: [
        TextButton(
          onPressed: _running ? null : _run,
          child: const Text('Run again'),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final line in _lines)
          Text(line, style: const TextStyle(fontFamily: 'monospace')),
      ],
    ),
  );
}

class _Session {
  _Session(this.handler);

  final OffbeatAudioHandler handler;
  final failures = <PlaybackFailure>[];
  final states = <(AudioProcessingState, bool, int?)>[];
  final subscriptions = <StreamSubscription<Object?>>[];

  /// Sets the queue; false (and logged) when loading takes over 8 s.
  Future<bool> load(List<MediaItem> items) async {
    try {
      await handler.setQueue(items).timeout(const Duration(seconds: 8));
      return true;
    } on TimeoutException {
      // ignore: avoid_print
      print(
        'HARNESS load did not finish in 8 s (state '
        '${handler.playbackState.value.processingState.name})',
      );
      return false;
    }
  }

  /// Polls [ready] every 20 ms until it holds or [timeout] passes.
  Future<bool> waitFor(
    bool Function(OffbeatAudioHandler handler) ready,
    Duration timeout,
  ) async {
    final clock = Stopwatch()..start();
    while (clock.elapsed < timeout) {
      if (ready(handler)) return true;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    return ready(handler);
  }

  Future<void> close() async {
    for (final s in subscriptions) {
      await s.cancel();
    }
    await handler.dispose();
  }
}

class _Files {
  _Files(this.dir, this.sine);

  final Directory dir;
  final SplitSine sine;

  static Future<_Files> write() async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/wi024');
    await dir.create(recursive: true);
    final sine = SplitSine();
    await File('${dir.path}/sine_a.wav').writeAsBytes(sine.firstWav);
    await File('${dir.path}/sine_b.wav').writeAsBytes(sine.secondWav);
    return _Files(dir, sine);
  }

  MediaItem _item(String id, String file, Duration length) => MediaItem(
    id: id,
    title: file,
    duration: length,
    extras: {
      OffbeatMediaItems.uriKey: Uri.file('${dir.path}/$file').toString(),
    },
  );

  MediaItem get first => _item('test:a', 'sine_a.wav', sine.firstLength);
  MediaItem get second => _item('test:b', 'sine_b.wav', sine.secondLength);
  MediaItem get missing =>
      _item('test:missing', 'does_not_exist.wav', Duration.zero);
  MediaItem get missing2 =>
      _item('test:missing2', 'also_missing.wav', Duration.zero);

  /// A copy of the first file, to delete while it is queued.
  Future<MediaItem> copyToDelete() async {
    await File('${dir.path}/sine_a.wav').copy('${dir.path}/doomed.wav');
    return _item('test:doomed', 'doomed.wav', sine.firstLength);
  }

  MediaItem copyOfFirst(int n) =>
      _item('test:a$n', 'sine_a.wav', sine.firstLength);
}

/// The settings' defaults (both on).
class _Preferences implements InterruptionPreferences {
  const _Preferences();

  @override
  bool get resumeAfterCall => true;

  @override
  bool get pauseOnHeadphonesDisconnect => true;
}
