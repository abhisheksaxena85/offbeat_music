import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_access_spike/src/library_channel.dart';

// Fictional rows only.
Map<String, Object?> _row(int id, {Object? durationMs = 61000}) => {
  'id': id,
  'title': 'Test Song $id',
  'artist': 'Test Artist',
  'album': 'Test Album',
  'durationMs': durationMs,
  'uri': 'content://media/external/audio/media/$id',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('offbeat.spike/library');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'platformInfo':
              return {'os': 'Android 17 (API 37)', 'device': 'Test Phone'};
            case 'requestAccess':
              return true;
            case 'queryTracks':
              final limit = (call.arguments as Map)['limit'] as int;
              return {
                'total': 60,
                'elapsedMs': 12.5,
                'tracks': [for (var i = 1; i <= limit; i++) _row(i)],
              };
            case 'artwork':
              return {
                'bytes': Uint8List.fromList([1, 2, 3]),
                'elapsedMs': 3,
              };
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('SpikeTrack', () {
    test('reads a full row', () {
      final track = SpikeTrack.fromMap(_row(7));
      expect(track.id, 7);
      expect(track.title, 'Test Song 7');
      expect(track.artist, 'Test Artist');
      expect(track.album, 'Test Album');
      expect(track.duration, const Duration(seconds: 61));
      expect(track.uri, 'content://media/external/audio/media/7');
    });

    test('missing text and duration fall back to empty and zero', () {
      final track = SpikeTrack.fromMap({'id': 1});
      expect(track.title, '');
      expect(track.artist, '');
      expect(track.album, '');
      expect(track.uri, '');
      expect(track.duration, Duration.zero);
    });

    test('duration label is m:ss below an hour and h:mm:ss above', () {
      String label(int ms) =>
          SpikeTrack.fromMap(_row(1, durationMs: ms)).durationLabel;
      expect(label(0), '0:00');
      expect(label(5000), '0:05');
      expect(label(61000), '1:01');
      expect(label(3599000), '59:59');
      expect(label(3661000), '1:01:01');
    });
  });

  test('LibraryQuery reads the iOS skipped count, zero when absent', () {
    final ios = LibraryQuery.fromMap({
      'total': 2,
      'skipped': 3,
      'elapsedMs': 1,
      'tracks': [_row(1), _row(2)],
    });
    expect(ios.skipped, 3);
    final android = LibraryQuery.fromMap({
      'total': 0,
      'elapsedMs': 1,
      'tracks': const <Object?>[],
    });
    expect(android.skipped, 0);
  });

  test('formatDuration matches the track label', () {
    expect(formatDuration(const Duration(seconds: 2)), '0:02');
    expect(formatDuration(const Duration(minutes: 61, seconds: 1)), '1:01:01');
  });

  group('LibraryChannel', () {
    test('queryTracks sends the limit and parses the answer', () async {
      final query = await const LibraryChannel().queryTracks(limit: 50);
      expect(calls.single.method, 'queryTracks');
      expect(calls.single.arguments, {'limit': 50});
      expect(query.total, 60);
      expect(query.elapsedMs, 12.5);
      expect(query.tracks, hasLength(50));
      expect(query.tracks.first.title, 'Test Song 1');
    });

    test('requestAccess returns the platform answer', () async {
      expect(await const LibraryChannel().requestAccess(), isTrue);
    });

    test('artwork sends the id and returns the bytes', () async {
      final art = await const LibraryChannel().artwork(9);
      expect(calls.single.arguments, {'id': 9});
      expect(art.bytes, [1, 2, 3]);
      expect(art.elapsedMs, 3);
    });

    test('platformInfo returns the strings', () async {
      final info = await const LibraryChannel().platformInfo();
      expect(info['device'], 'Test Phone');
    });
  });
}
