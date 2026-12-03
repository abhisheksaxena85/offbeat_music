// WI-052 error state "file missing or unreadable: skip + message": the
// handler's failure reports grouped into one notice per burst.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/playback_failure.dart';
import 'package:offbeat_music/features/player/data/playback_notices.dart';

PlaybackFailure failure(String title, {bool skipped = true}) => PlaybackFailure(
  index: 0,
  item: MediaItem(id: title, title: title),
  cause: PlaybackFailureCause.playbackError,
  skipped: skipped,
);

void main() {
  test(
    'failures close together make one notice, sent after the window',
    () async {
      const window = Duration(milliseconds: 80);
      final failures = StreamController<PlaybackFailure>();
      final notices = <PlaybackNotice>[];
      groupPlaybackFailures(
        failures.stream,
        window: window,
      ).listen(notices.add);

      failures
        ..add(failure('One'))
        ..add(failure('Two'));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      failures.add(failure('Three'));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(notices, isEmpty, reason: 'the window starts again');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(notices, [
        const PlaybackNotice(titles: ['One', 'Two', 'Three'], stopped: false),
      ]);

      // Later: a notice of its own; nothing playable left: stopped.
      failures.add(failure('Four', skipped: false));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(notices, hasLength(2));
      expect(
        notices.last,
        const PlaybackNotice(titles: ['Four'], stopped: true),
      );
    },
  );

  test('what is pending is sent when the reports end', () async {
    final failures = StreamController<PlaybackFailure>();
    final done = groupPlaybackFailures(failures.stream).toList();
    failures.add(failure('One'));
    await failures.close();
    expect(await done, [
      const PlaybackNotice(titles: ['One'], stopped: false),
    ]);
  });
}
