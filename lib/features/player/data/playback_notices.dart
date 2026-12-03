import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'audio_providers.dart';
import 'playback_failure.dart';

part 'playback_notices.g.dart';

// WI-052 error state "file missing or unreadable: skip + message". The
// handler already skips what it cannot play (WI-024, BUG-002) and reports
// each item once on `OffbeatAudioHandler.failures`; this turns those reports
// into what the person is told, one message for failures that arrive
// together (a queue with several missing files reports them at once).

/// What to tell the person about songs that could not be played.
final class PlaybackNotice {
  const PlaybackNotice({
    required this.titles,
    required this.stopped,
    this.notCastable = false,
  });

  /// The titles of the songs, in the order they failed.
  final List<String> titles;

  /// True when nothing playable was left and playback stopped; false when
  /// it went on with other songs.
  final bool stopped;

  /// True when every song was passed over because the Cast device cannot
  /// play its format (WI-062), not because its file is missing.
  final bool notCastable;

  @override
  bool operator ==(Object other) =>
      other is PlaybackNotice &&
      other.stopped == stopped &&
      other.notCastable == notCastable &&
      listEquals(other.titles, titles);

  @override
  int get hashCode => Object.hash(stopped, notCastable, Object.hashAll(titles));

  @override
  String toString() =>
      'PlaybackNotice($titles, stopped: $stopped, notCastable: $notCastable)';
}

/// [failures] grouped into notices: failures less than [window] apart make
/// one notice, sent [window] after the last of them.
Stream<PlaybackNotice> groupPlaybackFailures(
  Stream<PlaybackFailure> failures, {
  Duration window = const Duration(milliseconds: 400),
}) {
  late final StreamController<PlaybackNotice> out;
  StreamSubscription<PlaybackFailure>? subscription;
  Timer? timer;
  final pending = <PlaybackFailure>[];

  void flush() {
    timer = null;
    if (pending.isEmpty) return;
    out.add(
      PlaybackNotice(
        titles: [for (final f in pending) f.item.title],
        stopped: pending.any((f) => !f.skipped),
        notCastable: pending.every(
          (f) => f.cause == PlaybackFailureCause.notCastable,
        ),
      ),
    );
    pending.clear();
  }

  out = StreamController<PlaybackNotice>(
    onListen: () {
      subscription = failures.listen(
        (failure) {
          pending.add(failure);
          timer?.cancel();
          timer = Timer(window, flush);
        },
        onError: out.addError,
        onDone: () {
          timer?.cancel();
          flush();
          unawaited(out.close());
        },
      );
    },
    onCancel: () async {
      timer?.cancel();
      timer = null;
      await subscription?.cancel();
    },
  );
  return out.stream;
}

/// The notices about songs the player skipped or could not play (WI-052),
/// from the app's audio handler. The shells show them above the dock.
@Riverpod(keepAlive: true)
Stream<PlaybackNotice> playbackNotices(Ref ref) =>
    groupPlaybackFailures(ref.watch(audioHandlerProvider).failures);
