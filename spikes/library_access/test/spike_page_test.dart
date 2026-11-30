import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_access_spike/main.dart';
import 'package:library_access_spike/src/track_player.dart';

/// Records what the page asks to play; never touches a real audio player.
class FakeTrackPlayer implements TrackPlayer {
  FakeTrackPlayer({this.failWith});

  /// When set, [play] throws it, like a source that cannot be loaded.
  final Exception? failWith;
  final played = <String>[];
  int stops = 0;
  bool disposed = false;

  @override
  Future<Duration?> play(String uri) async {
    played.add(uri);
    if (failWith case final error?) throw error;
    return const Duration(seconds: 90);
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Stream<Duration> get position => Stream.value(const Duration(seconds: 2));

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  const channel = MethodChannel('offbeat.spike/library');

  void mockPlatform({required bool granted, int? skipped}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'platformInfo':
              return {'os': 'Android 17 (API 37)', 'device': 'Test Phone'};
            case 'requestAccess':
              return granted;
            case 'queryTracks':
              return {
                'total': 3,
                'skipped': ?skipped,
                'elapsedMs': 4.25,
                'tracks': [
                  for (var i = 1; i <= 3; i++)
                    {
                      'id': i,
                      'title': 'Test Song $i',
                      'artist': 'Test Artist',
                      'album': 'Test Album',
                      'durationMs': 90000,
                      'uri': 'content://media/external/audio/media/$i',
                    },
                ],
              };
            case 'artwork':
              // No track has embedded artwork in this fake.
              return {'bytes': null, 'elapsedMs': 1};
          }
          return null;
        });
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('lists the tracks and the query time once access is granted', (
    tester,
  ) async {
    mockPlatform(granted: true);
    await tester.pumpWidget(SpikeApp(createPlayer: FakeTrackPlayer.new));
    await tester.pump();
    expect(find.text('Android 17 (API 37) · Test Phone'), findsOneWidget);

    await tester.tap(find.text('Read library'));
    await tester.pumpAndSettle();

    expect(find.text('3 of 3 tracks · query 4.3 ms'), findsOneWidget);
    expect(find.text('Test Song 1'), findsOneWidget);
    expect(find.text('Test Artist · Test Album'), findsNWidgets(3));
    expect(find.text('1:30'), findsNWidgets(3));
    expect(find.byKey(const Key('artwork')), findsNothing);
  });

  testWidgets('says so when access is denied', (tester) async {
    mockPlatform(granted: false);
    await tester.pumpWidget(SpikeApp(createPlayer: FakeTrackPlayer.new));
    await tester.tap(find.text('Read library'));
    await tester.pumpAndSettle();

    expect(find.text('Access denied.'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  Future<void> readLibrary(WidgetTester tester, TrackPlayer player) async {
    mockPlatform(granted: true);
    await tester.pumpWidget(SpikeApp(createPlayer: () => player));
    await tester.tap(find.text('Read library'));
    await tester.pumpAndSettle();
  }

  testWidgets('tapping a track plays its content:// URI', (tester) async {
    final player = FakeTrackPlayer();
    await readLibrary(tester, player);

    await tester.tap(find.text('Test Song 2'));
    await tester.pumpAndSettle();

    expect(player.played, ['content://media/external/audio/media/2']);
    expect(find.byKey(const Key('now-playing')), findsOneWidget);
    final status = tester.widget<Text>(find.byKey(const Key('play-status')));
    expect(status.data, startsWith('Playing · loaded in '));
    expect(status.data, contains('length 1:30'));
    expect(status.data, endsWith('at 0:02'));
  });

  testWidgets('stop clears the now-playing row', (tester) async {
    final player = FakeTrackPlayer();
    await readLibrary(tester, player);
    await tester.tap(find.text('Test Song 1'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Stop'));
    await tester.pumpAndSettle();

    expect(player.stops, 1);
    expect(find.byKey(const Key('now-playing')), findsNothing);
  });

  testWidgets('shows the error when the source cannot be loaded', (
    tester,
  ) async {
    final player = FakeTrackPlayer(failWith: Exception('source error'));
    await readLibrary(tester, player);

    await tester.tap(find.text('Test Song 3'));
    await tester.pumpAndSettle();

    final status = tester.widget<Text>(find.byKey(const Key('play-status')));
    expect(status.data, startsWith('Playback failed: Exception: source error'));
  });

  testWidgets('disposes the player with the page', (tester) async {
    final player = FakeTrackPlayer();
    await readLibrary(tester, player);

    await tester.pumpWidget(const SizedBox());

    expect(player.disposed, isTrue);
  });

  testWidgets('shows how many iOS items had no asset URL', (tester) async {
    mockPlatform(granted: true, skipped: 4);
    await tester.pumpWidget(SpikeApp(createPlayer: FakeTrackPlayer.new));
    await tester.tap(find.text('Read library'));
    await tester.pumpAndSettle();

    expect(
      find.text('3 of 3 tracks · query 4.3 ms · 4 without asset URL'),
      findsOneWidget,
    );
  });
}
