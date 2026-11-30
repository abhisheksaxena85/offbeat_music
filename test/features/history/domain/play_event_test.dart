import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/history/domain/play_event.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';

import '../../value_equality.dart';

void main() {
  final played = DateTime.utc(2026, 6, 3, 7, 45);

  PlayEvent event({
    int id = 1,
    int trackId = 101,
    DateTime? playedAt,
    Duration listened = const Duration(minutes: 3, seconds: 42),
  }) => PlayEvent(
    id: id,
    trackId: MediaId.mediaStore(trackId),
    playedAt: playedAt ?? played,
    listened: listened,
  );

  test('PlayEvent value equality covers every field', () {
    expectValueEquality(event(), event(), {
      'id': event(id: 2),
      'trackId': event(trackId: 102),
      'playedAt': event(playedAt: played.add(const Duration(minutes: 4))),
      'listened': event(listened: const Duration(seconds: 30)),
    });
  });
}
