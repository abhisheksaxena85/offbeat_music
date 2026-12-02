// HomeWidgetBridge (WI-050): what it writes for the widgets, only what
// changed, newest snapshot wins, failures. Fakes only, fictional songs.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/widgets/data/home_widget_bridge.dart';
import 'package:offbeat_music/features/widgets/domain/widget_snapshot.dart';

import '../support/fake_widget_store.dart';

const accent = 0xFFF2C9A0;
const accentLight = 0xFF7A5A00;
const onAccent = 0xFF1B1505;

WidgetTrack song(int n, {bool artwork = true}) => WidgetTrack(
  title: 'Song $n',
  artist: 'Artist $n',
  artwork: artwork ? Uri.file('/art/cover$n.jpg') : null,
);

WidgetSnapshot snapshot({
  WidgetTrack? track,
  bool playing = false,
  double? progress,
  bool studio = false,
  List<WidgetTrack> upNext = const [],
}) => WidgetSnapshot(
  track: track,
  playing: playing,
  progress: progress,
  accent: accent,
  accentLight: accentLight,
  onAccent: onAccent,
  studio: studio,
  upNext: upNext,
);

void main() {
  late FakeWidgetStore store;
  late FakeThumbnails thumbnails;
  late HomeWidgetBridge bridge;

  setUp(() {
    store = FakeWidgetStore();
    thumbnails = FakeThumbnails();
    bridge = HomeWidgetBridge(
      store: store,
      thumbnails: thumbnails,
      processId: 4242,
    );
  });

  test('the first snapshot writes every key and redraws once', () async {
    await bridge.show(
      snapshot(
        track: song(1),
        playing: true,
        progress: 0.38,
        studio: true,
        upNext: [song(2), song(3, artwork: false)],
      ),
    );

    expect(store.saves, hasLength(1));
    expect(store.redraws, 1);
    expect(store.values, {
      WidgetKeys.hasTrack: true,
      WidgetKeys.title: 'Song 1',
      WidgetKeys.artist: 'Artist 1',
      WidgetKeys.artwork: '/thumbs/cover1.jpg-432.png',
      WidgetKeys.playing: true,
      WidgetKeys.progress: 380,
      WidgetKeys.accent: '#FFF2C9A0',
      WidgetKeys.accentLight: '#FF7A5A00',
      WidgetKeys.onAccent: '#FF1B1505',
      WidgetKeys.studio: true,
      WidgetKeys.upNextCount: 2,
      WidgetKeys.processId: 4242,
      WidgetKeys.upNextTitle(0): 'Song 2',
      WidgetKeys.upNextArtist(0): 'Artist 2',
      WidgetKeys.upNextArtwork(0): '/thumbs/cover2.jpg-108.png',
      WidgetKeys.upNextTitle(1): 'Song 3',
      WidgetKeys.upNextArtist(1): 'Artist 3',
      WidgetKeys.upNextArtwork(1): '',
      WidgetKeys.upNextTitle(2): '',
      WidgetKeys.upNextArtist(2): '',
      WidgetKeys.upNextArtwork(2): '',
    });
    expect(bridge.written, store.values);
    expect(thumbnails.made, [
      (Uri.file('/art/cover1.jpg'), WidgetSizes.artwork),
      (Uri.file('/art/cover2.jpg'), WidgetSizes.upNextArtwork),
    ]);
  });

  test('nothing playing: no song, not playing, no artwork', () async {
    await bridge.show(snapshot(playing: true));

    expect(store.values[WidgetKeys.hasTrack], false);
    expect(store.values[WidgetKeys.title], '');
    expect(store.values[WidgetKeys.artist], '');
    expect(store.values[WidgetKeys.artwork], '');
    expect(store.values[WidgetKeys.playing], false);
    expect(store.values[WidgetKeys.progress], -1);
    expect(store.values[WidgetKeys.upNextCount], 0);
    expect(thumbnails.made, isEmpty);
  });

  test('the same snapshot again writes and redraws nothing', () async {
    await bridge.show(snapshot(track: song(1)));
    await bridge.show(snapshot(track: song(1)));

    expect(store.saves, hasLength(1));
    expect(store.redraws, 1);
  });

  test('only the values that changed are written', () async {
    await bridge.show(snapshot(track: song(1)));
    await bridge.show(snapshot(track: song(1), playing: true));

    expect(store.saves.last, {WidgetKeys.playing: true});
    expect(store.redraws, 2);

    await bridge.show(snapshot(track: song(2), playing: true));
    expect(store.saves.last, {
      WidgetKeys.title: 'Song 2',
      WidgetKeys.artist: 'Artist 2',
      WidgetKeys.artwork: '/thumbs/cover2.jpg-432.png',
    });
  });

  test('progress is written in thousandths, clamped', () async {
    await bridge.show(snapshot(track: song(1), progress: 0.1234));
    expect(store.values[WidgetKeys.progress], 123);
    await bridge.show(snapshot(track: song(1), progress: 1.4));
    expect(store.values[WidgetKeys.progress], 1000);
    await bridge.show(snapshot(track: song(1), progress: -0.2));
    expect(store.values[WidgetKeys.progress], 0);
  });

  test('up next keeps three songs at most', () {
    final s = snapshot(upNext: [for (var n = 1; n <= 5; n++) song(n)]);
    expect(s.upNext, [song(1), song(2), song(3)]);
  });

  test(
    'snapshots shown while one is written collapse into the newest',
    () async {
      store.gate = Completer<void>();
      final first = bridge.show(snapshot(track: song(1)));
      await pumpEventQueue();
      unawaited(bridge.show(snapshot(track: song(2))));
      final last = bridge.show(snapshot(track: song(3)));
      store.gate!.complete();
      await Future.wait([first, last]);

      expect(
        [for (final s in store.saves) s[WidgetKeys.title]],
        ['Song 1', 'Song 3'],
      );
      expect(store.values[WidgetKeys.title], 'Song 3');
    },
  );

  test('artwork that gives no thumbnail is written as none', () async {
    thumbnails.unreadable.add(Uri.file('/art/cover1.jpg'));
    await bridge.show(snapshot(track: song(1)));
    expect(store.values[WidgetKeys.artwork], '');
  });

  test('thumbnails no longer shown are let go after each write', () async {
    await bridge.show(
      snapshot(track: song(1), studio: true, upNext: [song(2)]),
    );
    expect(thumbnails.kept.last, {
      '/thumbs/cover1.jpg-432.png',
      '/thumbs/cover2.jpg-108.png',
    });

    await bridge.show(snapshot(track: song(3)));
    expect(thumbnails.kept.last, {'/thumbs/cover3.jpg-432.png'});
  });

  test('after a failed write the next snapshot writes every key', () async {
    await bridge.show(snapshot(track: song(1)));
    store.failNext = PlatformException(code: 'io');
    final logs = <String?>[];
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message);
    addTearDown(() => debugPrint = print);

    await bridge.show(snapshot(track: song(1), playing: true));
    expect(store.saves, hasLength(1));
    expect(logs.first, contains('Offbeat widgets: not updated'));

    await bridge.show(snapshot(track: song(1), playing: true));
    expect(store.saves.last, hasLength(store.values.length));
    expect(store.values[WidgetKeys.playing], true);
  });

  test('without the widget plugin the bridge stops quietly', () async {
    store.failNext = MissingPluginException('home_widget');
    await bridge.show(snapshot(track: song(1)));
    await bridge.show(snapshot(track: song(2)));

    expect(store.saves, isEmpty);
    expect(store.redraws, 0);
  });

  test('colours are written as #AARRGGBB', () {
    expect(widgetColor(0xFF1B1505), '#FF1B1505');
    expect(widgetColor(0x0A0B0C0D), '#0A0B0C0D');
  });
}
