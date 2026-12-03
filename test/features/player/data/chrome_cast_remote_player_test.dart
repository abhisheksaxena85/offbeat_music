// WI-062 session 3: the receiver's player over flutter_chrome_cast's remote
// media client (faked): what is sent, and how statuses read.

import 'dart:async';

import 'package:flutter_chrome_cast/entities.dart';
import 'package:flutter_chrome_cast/enums.dart';
import 'package:flutter_chrome_cast/media.dart';
import 'package:flutter_chrome_cast/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/data/chrome_cast_remote_player.dart';
import 'package:offbeat_music/features/player/domain/remote_player.dart';

final class _FakeClient
    implements GoogleCastRemoteMediaClientPlatformInterface {
  final calls = <String>[];
  List<GoogleCastQueueItem> loadedItems = const [];
  GoogleCastQueueLoadOptions? loadOptions;
  List<GoogleCastQueueItem> inserted = const [];
  int? insertedBefore;
  GoogleCastMediaSeekOption? seekOption;
  final _status = StreamController<GoggleCastMediaStatus?>.broadcast();

  @override
  GoggleCastMediaStatus? mediaStatus;

  @override
  Stream<GoggleCastMediaStatus?> get mediaStatusStream => _status.stream;

  @override
  Duration get playerPosition => const Duration(seconds: 12);

  @override
  Stream<Duration> get playerPositionStream => const Stream.empty();

  @override
  Future<void> queueLoadItems(
    List<GoogleCastQueueItem> queueItems, {
    GoogleCastQueueLoadOptions? options,
  }) async {
    calls.add('queueLoadItems');
    loadedItems = queueItems;
    loadOptions = options;
  }

  @override
  Future<void> queueInsertItems(
    List<GoogleCastQueueItem> items, {
    int? beforeItemWithId,
  }) async {
    calls.add('queueInsertItems');
    inserted = items;
    insertedBefore = beforeItemWithId;
  }

  @override
  Future<void> seek(GoogleCastMediaSeekOption option) async {
    calls.add('seek');
    seekOption = option;
  }

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<void> setPlaybackRate(double rate) async => calls.add('rate $rate');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

GoggleCastMediaStatus _status(
  CastMediaPlayerState state, {
  String? url,
  GoogleCastMediaIdleReason? idle,
}) => GoogleCastAndroidMediaStatus(
  mediaSessionID: 1,
  playerState: state,
  idleReason: idle,
  playbackRate: 1,
  mediaInformation: url == null
      ? null
      : GoogleCastMediaInformationAndroid(
          contentId: url,
          streamType: CastMediaStreamType.buffered,
          contentType: 'audio/mpeg',
          duration: const Duration(minutes: 3),
        ),
  volume: 1,
  isMuted: false,
  repeatMode: GoogleCastMediaRepeatMode.off,
);

void main() {
  late _FakeClient client;
  late ChromeCastRemotePlayer player;
  final song = RemoteItem(
    url: Uri.parse('http://192.168.1.20:4000/tok/e1'),
    contentType: 'audio/flac',
    title: 'Song 1',
    artist: 'Test Artist',
    album: 'Test Album',
    artUrl: Uri.parse('http://192.168.1.20:4000/tok/ae1'),
    duration: const Duration(minutes: 3),
  );

  setUp(() {
    client = _FakeClient();
    player = ChromeCastRemotePlayer(client: client);
  });

  test('load sends a music track at the position, paused or playing, '
      'repeat one as the receiver\'s', () async {
    await player.load([song], position: const Duration(seconds: 70));
    final item = client.loadedItems.single;
    expect(item.autoPlay, isFalse);
    final media = item.mediaInformation;
    expect(media.contentId, song.url.toString());
    expect(media.contentUrl, song.url);
    expect(media.contentType, 'audio/flac');
    expect(media.streamType, CastMediaStreamType.buffered);
    final metadata = media.metadata! as GoogleCastMusicMediaMetadata;
    expect(metadata.title, 'Song 1');
    expect(metadata.artist, 'Test Artist');
    expect(metadata.albumName, 'Test Album');
    expect(metadata.images!.single.url, song.artUrl);
    expect(client.loadOptions!.playPosition, const Duration(seconds: 70));
    expect(client.loadOptions!.repeatMode, GoogleCastMediaRepeatMode.off);

    await player.load([song], play: true, repeatOne: true);
    expect(client.loadedItems.single.autoPlay, isTrue);
    expect(client.loadOptions!.repeatMode, GoogleCastMediaRepeatMode.single);
  });

  test('append goes at the end (item 0, Cast\'s "no item")', () async {
    await player.append([song]);
    expect(client.insertedBefore, 0);
    expect(client.inserted.single.autoPlay, isTrue);
  });

  test('a seek keeps play or pause; rate, play, pause, stop', () async {
    await player.seek(const Duration(seconds: 5));
    expect(
      client.seekOption!.resumeState,
      GoogleCastMediaResumeState.unchanged,
    );
    await player.setRate(1.5);
    await player.play();
    await player.pause();
    await player.stop();
    expect(client.calls, ['seek', 'rate 1.5', 'play', 'pause', 'stop']);
  });

  test('a picture-less song is sent without images', () {
    final item = queueItemOf(
      RemoteItem(url: song.url, contentType: 'audio/mpeg', title: 'X'),
      autoPlay: true,
    );
    final metadata =
        item.mediaInformation.metadata! as GoogleCastMusicMediaMetadata;
    expect(metadata.images, isEmpty);
  });

  test('statuses read as RemoteStatus', () {
    expect(remoteStatusOf(null), RemoteStatus.idle);
    final playing = remoteStatusOf(
      _status(CastMediaPlayerState.playing, url: song.url.toString()),
    );
    expect(playing.state, RemotePlayerState.playing);
    expect(playing.currentUrl, song.url);
    expect(playing.duration, const Duration(minutes: 3));
    final finished = remoteStatusOf(
      _status(
        CastMediaPlayerState.idle,
        idle: GoogleCastMediaIdleReason.finished,
      ),
    );
    expect(finished.state, RemotePlayerState.idle);
    expect(finished.idleReason, RemoteIdleReason.finished);
    expect(finished.currentUrl, isNull);
    expect(
      remoteStatusOf(
        _status(
          CastMediaPlayerState.idle,
          idle: GoogleCastMediaIdleReason.error,
        ),
      ).idleReason,
      RemoteIdleReason.error,
    );
    expect(player.position, const Duration(seconds: 12));
  });
}
