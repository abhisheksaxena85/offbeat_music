import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_chrome_cast/common.dart';
import 'package:flutter_chrome_cast/entities.dart';
import 'package:flutter_chrome_cast/enums.dart';
import 'package:flutter_chrome_cast/media.dart';

import '../domain/remote_player.dart';

/// [RemotePlayer] through flutter_chrome_cast's remote media client
/// (WI-062): the Default Media Receiver's player in the current session.
///
/// Notes on the plugin (2.0.0): load and seek positions are whole seconds;
/// an append must name item 0 (Cast's "no item": at the end), as the
/// plugin's own default (-1) is not one.
final class ChromeCastRemotePlayer implements RemotePlayer {
  ChromeCastRemotePlayer({GoogleCastRemoteMediaClientPlatformInterface? client})
    : _client = client ?? GoogleCastRemoteMediaClient.instance;

  final GoogleCastRemoteMediaClientPlatformInterface _client;

  @override
  RemoteStatus get status => remoteStatusOf(_client.mediaStatus);

  @override
  Stream<RemoteStatus> get statuses =>
      _client.mediaStatusStream.map(remoteStatusOf);

  @override
  Duration get position => _client.playerPosition;

  @override
  Stream<Duration> get positions => _client.playerPositionStream;

  @override
  Future<void> load(
    List<RemoteItem> items, {
    Duration position = Duration.zero,
    bool play = false,
    bool repeatOne = false,
  }) => _client.queueLoadItems(
    [
      for (var i = 0; i < items.length; i++)
        queueItemOf(items[i], autoPlay: i > 0 || play),
    ],
    options: GoogleCastQueueLoadOptions(
      playPosition: position,
      repeatMode: repeatOne
          ? GoogleCastMediaRepeatMode.single
          : GoogleCastMediaRepeatMode.off,
    ),
  );

  @override
  Future<void> append(List<RemoteItem> items) => _client.queueInsertItems([
    for (final item in items) queueItemOf(item, autoPlay: true),
  ], beforeItemWithId: 0);

  @override
  Future<void> play() => _client.play();

  @override
  Future<void> pause() => _client.pause();

  @override
  Future<void> seek(Duration position) => _client.seek(
    GoogleCastMediaSeekOption(
      position: position,
      resumeState: GoogleCastMediaResumeState.unchanged,
    ),
  );

  @override
  Future<void> setRate(double rate) => _client.setPlaybackRate(rate);

  @override
  Future<void> stop() => _client.stop();
}

/// [item] as a Cast queue item: a buffered music track, its URL as both
/// content id and URL, title, artist, album and picture.
@visibleForTesting
GoogleCastQueueItem queueItemOf(RemoteItem item, {required bool autoPlay}) =>
    GoogleCastQueueItem(
      autoPlay: autoPlay,
      preLoadTime: const Duration(seconds: 10),
      mediaInformation: GoogleCastMediaInformation(
        contentId: item.url.toString(),
        contentUrl: item.url,
        streamType: CastMediaStreamType.buffered,
        contentType: item.contentType,
        duration: item.duration,
        metadata: GoogleCastMusicMediaMetadata(
          title: item.title,
          artist: item.artist,
          albumName: item.album,
          images: [if (item.artUrl case final art?) GoogleCastImage(url: art)],
        ),
      ),
    );

/// The plugin's [status] as a [RemoteStatus].
@visibleForTesting
RemoteStatus remoteStatusOf(GoggleCastMediaStatus? status) {
  if (status == null) return RemoteStatus.idle;
  final media = status.mediaInformation;
  final url =
      media?.contentUrl ??
      (media == null || media.contentId.isEmpty
          ? null
          : Uri.tryParse(media.contentId));
  return RemoteStatus(
    switch (status.playerState) {
      CastMediaPlayerState.playing => RemotePlayerState.playing,
      CastMediaPlayerState.paused => RemotePlayerState.paused,
      CastMediaPlayerState.buffering => RemotePlayerState.buffering,
      CastMediaPlayerState.loading => RemotePlayerState.loading,
      CastMediaPlayerState.idle ||
      CastMediaPlayerState.unknown => RemotePlayerState.idle,
    },
    currentUrl: url == null || url.toString().isEmpty ? null : url,
    idleReason: switch (status.idleReason) {
      null || GoogleCastMediaIdleReason.none => RemoteIdleReason.none,
      GoogleCastMediaIdleReason.finished => RemoteIdleReason.finished,
      GoogleCastMediaIdleReason.cancelled => RemoteIdleReason.cancelled,
      GoogleCastMediaIdleReason.interrupted => RemoteIdleReason.interrupted,
      GoogleCastMediaIdleReason.error => RemoteIdleReason.error,
    },
    duration: media?.duration,
  );
}
