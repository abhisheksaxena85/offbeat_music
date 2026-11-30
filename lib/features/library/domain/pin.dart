import 'album.dart';
import 'artist.dart';
import 'media_id.dart';
import 'playlist_summary.dart';

/// What can be pinned to the top of the Library (S-13, I-10).
enum PinKind { likedSongs, album, artist, playlist }

/// The thing a pin points at.
sealed class PinTarget {
  const PinTarget();

  PinKind get kind;

  /// The target's id in its stored form: `MediaId.value`, a playlist id, or
  /// empty for Liked songs.
  String get key;

  /// The target stored as [kind] + [key], or null when they do not make a
  /// valid target (an unknown kind or a malformed id).
  static PinTarget? tryParse(String kind, String key) {
    switch (kind) {
      case 'likedSongs':
        return key.isEmpty ? const LikedSongsPin() : null;
      case 'album':
        final id = MediaId.tryParse(key);
        return id == null ? null : AlbumPin(id);
      case 'artist':
        final id = MediaId.tryParse(key);
        return id == null ? null : ArtistPin(id);
      case 'playlist':
        final id = int.tryParse(key);
        return id == null || id < 0 || '$id' != key ? null : PlaylistPin(id);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is PinTarget && other.kind == kind && other.key == key;

  @override
  int get hashCode => Object.hash(kind, key);

  @override
  String toString() => 'PinTarget(${kind.name}${key.isEmpty ? '' : ' $key'})';
}

/// The Liked songs playlist (built from likes, not stored as a playlist).
final class LikedSongsPin extends PinTarget {
  const LikedSongsPin();

  @override
  PinKind get kind => PinKind.likedSongs;

  @override
  String get key => '';
}

final class AlbumPin extends PinTarget {
  const AlbumPin(this.albumId);

  final MediaId albumId;

  @override
  PinKind get kind => PinKind.album;

  @override
  String get key => albumId.value;
}

final class ArtistPin extends PinTarget {
  const ArtistPin(this.artistId);

  final MediaId artistId;

  @override
  PinKind get kind => PinKind.artist;

  @override
  String get key => artistId.value;
}

final class PlaylistPin extends PinTarget {
  const PlaylistPin(this.playlistId) : assert(playlistId >= 0);

  final int playlistId;

  @override
  PinKind get kind => PinKind.playlist;

  @override
  String get key => '$playlistId';
}

/// A pin with what it points at, as the Pinned row shows it.
sealed class PinnedItem {
  const PinnedItem();

  PinTarget get target;
}

final class PinnedLikedSongs extends PinnedItem {
  const PinnedLikedSongs({required this.trackCount}) : assert(trackCount >= 0);

  /// Liked tracks that are in the library.
  final int trackCount;

  @override
  PinTarget get target => const LikedSongsPin();

  @override
  bool operator ==(Object other) =>
      other is PinnedLikedSongs && other.trackCount == trackCount;

  @override
  int get hashCode => trackCount.hashCode;

  @override
  String toString() => 'PinnedLikedSongs($trackCount)';
}

final class PinnedAlbum extends PinnedItem {
  const PinnedAlbum(this.album);

  final Album album;

  @override
  PinTarget get target => AlbumPin(album.id);

  @override
  bool operator ==(Object other) =>
      other is PinnedAlbum && other.album == album;

  @override
  int get hashCode => album.hashCode;

  @override
  String toString() => 'PinnedAlbum($album)';
}

final class PinnedArtist extends PinnedItem {
  const PinnedArtist(this.artist);

  final Artist artist;

  @override
  PinTarget get target => ArtistPin(artist.id);

  @override
  bool operator ==(Object other) =>
      other is PinnedArtist && other.artist == artist;

  @override
  int get hashCode => artist.hashCode;

  @override
  String toString() => 'PinnedArtist($artist)';
}

final class PinnedPlaylist extends PinnedItem {
  const PinnedPlaylist(this.playlist);

  final PlaylistSummary playlist;

  @override
  PinTarget get target => PlaylistPin(playlist.playlist.id);

  @override
  bool operator ==(Object other) =>
      other is PinnedPlaylist && other.playlist == playlist;

  @override
  int get hashCode => playlist.hashCode;

  @override
  String toString() => 'PinnedPlaylist($playlist)';
}
