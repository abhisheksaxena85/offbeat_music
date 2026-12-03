import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../design/accent/accent_palette.dart';
import '../../../history/domain/play_source.dart';
import '../../../home/presentation/shared/daily_mixes.dart';
import '../../../home/presentation/shared/home_sections_controller.dart';
import '../../../library/data/library_providers.dart';
import '../../../library/data/track_lyrics.dart';
import '../../../library/domain/lyrics_cache_entry.dart';
import '../../../library/domain/media_id.dart';
import '../../../library/domain/track.dart';
import '../../../library/presentation/shared/album_quality.dart';
import '../../../playlists/data/like_providers.dart';
import '../../data/accent_providers.dart';
import '../../data/audio_output_providers.dart';
import '../../data/cast_providers.dart';
import '../../data/playback_providers.dart';
import '../../data/waveform_providers.dart';
import '../../domain/audio_output.dart';
import '../../domain/cast.dart';
import '../../domain/lyric_lines.dart';
import '../../domain/playback_progress.dart';
import '../../domain/repeat_mode.dart';

part 'now_playing_controller.g.dart';

// The shared Now Playing controller (S-30; WI-036): Simple's and Studio's
// Now Playing show the same track and give the same commands through these
// providers; only their layouts differ (ADR-001). Everything comes from the
// playback layer (WI-025) and the likes (`features/playlists`); the screen
// never touches the audio handler.

/// What Now Playing shows of a queue item: its title, artist and album, its
/// sleeve and length, and its library id (null for an item that is not a
/// library track, which can then not be liked or linked).
final class NowPlayingTrack {
  const NowPlayingTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    this.artwork,
    this.sleeve,
  });

  /// [item] as Now Playing shows it. Artwork only from a local file (the app
  /// makes no network calls).
  factory NowPlayingTrack.of(MediaItem item) {
    final art = item.artUri;
    return NowPlayingTrack(
      id: item.id,
      title: item.title,
      artist: item.artist ?? '',
      album: item.album ?? '',
      duration: item.duration ?? Duration.zero,
      artwork: art != null && art.scheme == 'file' ? art : null,
    );
  }

  /// The queue item's id (`MediaId.value` for library tracks).
  final String id;
  final String title;

  /// Empty when the tag is missing.
  final String artist;

  /// Empty when the tag is missing.
  final String album;

  /// The item's length; zero when unknown.
  final Duration duration;

  /// The sleeve's local file, or null for the placeholder.
  final Uri? artwork;

  /// A picture given directly instead of [artwork] (previews and
  /// comparison renders draw the design's sample sleeves this way, as S-06's
  /// Home previews do).
  final ImageProvider? sleeve;

  /// The library id, when the item is a library track.
  MediaId? get trackId => MediaId.tryParse(id);

  /// The sleeve as an image (null: the placeholder).
  ImageProvider? get image {
    if (sleeve case final sleeve?) return sleeve;
    final artwork = this.artwork;
    return artwork == null ? null : FileImage(File.fromUri(artwork));
  }

  @override
  bool operator ==(Object other) =>
      other is NowPlayingTrack &&
      other.id == id &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.duration == duration &&
      other.artwork == artwork &&
      other.sleeve == sleeve;

  @override
  int get hashCode =>
      Object.hash(id, title, artist, album, duration, artwork, sleeve);

  @override
  String toString() => 'NowPlayingTrack($id, $title)';
}

/// The current track, or null when nothing is queued.
@riverpod
NowPlayingTrack? nowPlayingTrack(Ref ref) {
  final item = ref.watch(currentTrackProvider);
  return item == null ? null : NowPlayingTrack.of(item);
}

/// The track that plays next (the first of Up Next, in play order; with
/// repeat all it wraps), or null: the sleeve peeking beside the current one
/// and Simple's "Up next" line.
@riverpod
NowPlayingTrack? nowPlayingNext(Ref ref) {
  final next = ref.watch(upNextProvider.select((u) => u.firstOrNull?.item));
  return next == null ? null : NowPlayingTrack.of(next);
}

/// The current track as the library has it (its album and artist ids for
/// the links, its format for Studio's quality chip); null when nothing
/// plays, the item is not a library track, or a rescan removed it. Read
/// again whenever the item changes, also when a tag edit refreshes the
/// playing item (WI-046: its album may have moved, ADR-010).
@riverpod
Future<Track?> nowPlayingLibraryTrack(Ref ref) async {
  final id = ref.watch(nowPlayingTrackProvider)?.trackId;
  if (id == null) return null;
  return ref.watch(trackRepositoryProvider).byId(id);
}

/// What Now Playing's "Playing from" names and opens (owner decision
/// 2026-12-02, WI-037): where the queue was started (`queueSourceProvider`,
/// WI-055) when it is a playlist, a daily mix, Liked songs or an artist;
/// the track's album for an album, for any other start, and when the
/// playlist, mix or artist is gone (a deleted playlist, yesterday's mix).
sealed class NowPlayingSource {
  const NowPlayingSource();
}

/// The current track's album; [albumId] is null until the library has
/// the track (or when it is not a library track): no link then.
final class NowPlayingAlbumSource extends NowPlayingSource {
  const NowPlayingAlbumSource(this.album, this.albumId);

  /// Empty when the tag is missing (the link is hidden).
  final String album;
  final MediaId? albumId;

  @override
  bool operator ==(Object other) =>
      other is NowPlayingAlbumSource &&
      other.album == album &&
      other.albumId == albumId;

  @override
  int get hashCode => Object.hash(album, albumId);
}

/// An app playlist, by its current name.
final class NowPlayingPlaylistSource extends NowPlayingSource {
  const NowPlayingPlaylistSource(this.name, this.playlistId);

  final String name;
  final int playlistId;

  @override
  bool operator ==(Object other) =>
      other is NowPlayingPlaylistSource &&
      other.name == name &&
      other.playlistId == playlistId;

  @override
  int get hashCode => Object.hash(name, playlistId);
}

/// One of today's daily mixes; its name comes from [kind] ("Jazz mix",
/// "Daily mix 1").
final class NowPlayingMixSource extends NowPlayingSource {
  const NowPlayingMixSource(this.kind, this.mixId);

  final DailyMixKind kind;
  final String mixId;

  @override
  bool operator ==(Object other) =>
      other is NowPlayingMixSource &&
      other.kind == kind &&
      other.mixId == mixId;

  @override
  int get hashCode => Object.hash(kind, mixId);
}

/// Liked songs.
final class NowPlayingLikedSource extends NowPlayingSource {
  const NowPlayingLikedSource();

  @override
  bool operator ==(Object other) => other is NowPlayingLikedSource;

  @override
  int get hashCode => (NowPlayingLikedSource).hashCode;
}

/// An artist, by name.
final class NowPlayingArtistSource extends NowPlayingSource {
  const NowPlayingArtistSource(this.name, this.artistId);

  final String name;
  final MediaId artistId;

  @override
  bool operator ==(Object other) =>
      other is NowPlayingArtistSource &&
      other.name == name &&
      other.artistId == artistId;

  @override
  int get hashCode => Object.hash(name, artistId);
}

/// "Playing from" for the current track ([NowPlayingSource]); null when
/// nothing is queued. A playlist, mix or artist still being read shows the
/// album until it is known.
@riverpod
NowPlayingSource? nowPlayingSource(Ref ref) {
  final track = ref.watch(nowPlayingTrackProvider);
  if (track == null) return null;
  final album = NowPlayingAlbumSource(
    track.album,
    ref.watch(nowPlayingLibraryTrackProvider).value?.albumId,
  );
  switch (ref.watch(queueSourceProvider)) {
    case PlaylistPlaySource(:final playlistId):
      final playlist = ref.watch(appPlaylistProvider(playlistId)).value;
      return playlist == null
          ? album
          : NowPlayingPlaylistSource(playlist.name, playlistId);
    case DailyMixPlaySource(:final mixId):
      final mixes = ref.watch(homeDailyMixesProvider).value ?? const [];
      final mix = mixes.where((m) => m.id == mixId).firstOrNull;
      return mix == null ? album : NowPlayingMixSource(mix.kind, mixId);
    case LikedSongsPlaySource():
      return const NowPlayingLikedSource();
    case ArtistPlaySource(:final artistId):
      final artist = ref.watch(artistProvider(artistId)).value;
      return artist == null
          ? album
          : NowPlayingArtistSource(artist.name, artistId);
    case AlbumPlaySource() || OtherPlaySource():
      return album;
  }
}

/// Whether the current track is liked (false while the likes load, and for
/// items that are not library tracks).
@riverpod
bool nowPlayingLiked(Ref ref) {
  final id = ref.watch(nowPlayingTrackProvider.select((t) => t?.trackId));
  if (id == null) return false;
  return ref.watch(isLikedProvider(id)).value ?? false;
}

/// Whether the transport shows "playing" (pause button, round): playing
/// also while loading or buffering, as the docks do.
@riverpod
bool nowPlayingPlaying(Ref ref) =>
    ref.watch(playbackStatusProvider.select((s) => s.playing));

/// Shuffle on or off, and the repeat mode, for the transport's toggles.
@riverpod
({bool shuffle, RepeatMode repeat}) nowPlayingModes(Ref ref) => (
  shuffle: ref.watch(shuffleEnabledProvider),
  repeat: ref.watch(repeatModeProvider),
);

/// How far the current track has played (for the seek bar and its times),
/// moving every `PlaybackProgress.uiTick` while playing.
@riverpod
PlaybackProgress nowPlayingProgress(Ref ref) =>
    ref.watch(playbackPositionProvider);

/// The accent of the current track's artwork (Brass while nothing plays,
/// while the first palette is computed, or for grey artwork); the page
/// cross-fades to it on a track change (`AnimatedAccent`, WI-016).
@riverpod
AccentPalette nowPlayingAccent(Ref ref) =>
    ref.watch(accentPaletteProvider).value ?? AccentPalette.fallback;

/// Studio's quality chip: the file's format with its bit depth (lossless)
/// or bitrate (lossy), and its sample rate when known.
final class NowPlayingQuality {
  const NowPlayingQuality(this.quality, {this.sampleRate});

  final AudioQuality quality;

  /// Samples per second (44100, 96000…); null when the scan read none.
  final int? sampleRate;

  /// [track]'s quality; null when its format is not one the chip names.
  static NowPlayingQuality? of(Track track) {
    final quality = AudioQuality.of([track]);
    if (quality == null) return null;
    final rate = track.sampleRate;
    return NowPlayingQuality(
      quality,
      sampleRate: rate == null || rate <= 0 ? null : rate,
    );
  }

  /// The sample rate in kHz as the chip writes it: whole numbers without a
  /// decimal (96), others with one (44.1); null without a rate.
  String? get kiloHertz {
    final rate = sampleRate;
    if (rate == null) return null;
    final khz = rate / 1000;
    return khz == khz.roundToDouble()
        ? khz.round().toString()
        : khz.toStringAsFixed(1);
  }

  @override
  bool operator ==(Object other) =>
      other is NowPlayingQuality &&
      other.quality == quality &&
      other.sampleRate == sampleRate;

  @override
  int get hashCode => Object.hash(quality, sampleRate);
}

/// The current track's quality (Studio's chip); null while unknown.
@riverpod
NowPlayingQuality? nowPlayingQuality(Ref ref) {
  final track = ref.watch(nowPlayingLibraryTrackProvider).value;
  return track == null ? null : NowPlayingQuality.of(track);
}

/// Where the music plays (Studio's output chip); the phone's speaker until
/// the outputs are read.
@riverpod
AudioOutput nowPlayingOutput(Ref ref) =>
    ref.watch(currentAudioOutputProvider).value ?? AudioOutput.speaker;

/// The Cast device music goes to, or null when it plays on the phone
/// (WI-063): Studio's output chip, the Studio tab and Car mode name it.
@riverpod
CastDevice? nowPlayingCastTarget(Ref ref) => ref.watch(castTargetProvider);

/// The current track's lyrics as lines (none while they load, for an item
/// that is not a library track, and when the file has none).
@riverpod
Future<LyricLines> nowPlayingLyrics(Ref ref) async {
  final id = ref.watch(nowPlayingTrackProvider.select((t) => t?.trackId));
  if (id == null) return LyricLines.none;
  final lyrics = await ref.watch(trackLyricsProvider(id).future);
  return switch (lyrics.kind) {
    LyricsKind.none => LyricLines.none,
    LyricsKind.plain => LyricLines.plain(lyrics.text),
    LyricsKind.synced => LyricLines.lrc(lyrics.text),
  };
}

/// Studio's lyric line: the line sung now (synced lyrics follow the
/// position), the first line of plain lyrics, or null when the song has
/// none; [loading] until they are read.
@riverpod
({bool loading, String? line}) nowPlayingLyricPreview(Ref ref) {
  final lyrics = ref.watch(nowPlayingLyricsProvider);
  final lines = lyrics.value;
  if (lines == null) return (loading: lyrics.isLoading, line: null);
  if (!lines.synced) {
    return (loading: false, line: lines.previewAt(Duration.zero));
  }
  final position = ref.watch(
    nowPlayingProgressProvider.select((p) => p.position),
  );
  return (loading: false, line: lines.previewAt(position));
}

/// The current track's waveform levels (0–1, start to end) for Studio's
/// waveform seek; null until made (the plain bar shows meanwhile) or when
/// it cannot be.
@riverpod
List<double>? nowPlayingWaveform(Ref ref) {
  final id = ref.watch(nowPlayingTrackProvider.select((t) => t?.trackId));
  if (id == null) return null;
  return ref.watch(trackWaveformProvider(id)).value;
}

/// The commands Now Playing gives: transport, seek, the two modes and like.
/// Each completes once it is done (a seek once the player has moved).
final class NowPlayingActions {
  const NowPlayingActions(this._ref);

  final Ref _ref;

  PlayerControls get _player => _ref.read(playerControlsProvider);

  /// Pauses when playing, else plays.
  Future<void> playPause() => _player.playPause();

  /// Restarts the track after 3 s, else goes to the one before.
  Future<void> previous() => _player.skipToPrevious();

  Future<void> next() => _player.skipToNext();

  /// Moves within the current track.
  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> toggleShuffle() => _player.toggleShuffle();

  /// Off → all → one → off.
  Future<void> cycleRepeat() => _player.cycleRepeat();

  /// Likes the current track, or unlikes it; returns whether it is liked
  /// now (null when nothing that can be liked is playing).
  Future<bool?> toggleLike() async {
    final id = _ref.read(nowPlayingTrackProvider)?.trackId;
    if (id == null) return null;
    return _ref.read(likeControlsProvider).toggle(id);
  }
}

@riverpod
NowPlayingActions nowPlayingActions(Ref ref) => NowPlayingActions(ref);
