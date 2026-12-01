import '../../library/domain/media_id.dart';

/// What a [PlaySource] points at.
enum PlaySourceKind { album, artist, playlist, liked, other }

/// Where a queue was started from, and so each play in it (WI-055): an
/// album, an artist, an app playlist, Liked songs, or anything else (a
/// list of songs, a search result, Home's "Recently played", a saved
/// queue). Home's "Jump back in" lists the albums, playlists and Liked
/// songs people started.
///
/// Stored as a kind and an id ([storedKind], [storedId]); "other" is stored
/// as null, as are plays recorded before sources existed (schema v4).
sealed class PlaySource {
  const PlaySource();

  /// Anything that is not an album, an artist, a playlist or Liked songs.
  static const PlaySource other = OtherPlaySource();

  /// The Liked songs playlist (built from likes).
  static const PlaySource liked = LikedSongsPlaySource();

  PlaySourceKind get kind;

  /// The kind as stored (`PlaySourceKind.name`), or null for [other].
  String? get storedKind => kind == PlaySourceKind.other ? null : kind.name;

  /// The id as stored: `MediaId.value`, a playlist id, or null (Liked songs
  /// and [other]).
  String? get storedId;

  /// The source stored as [kind] + [id]. Null, an unknown kind or an id
  /// that does not fit the kind read as [other], so a row this version
  /// cannot read never fails a query.
  static PlaySource fromStored(String? kind, String? id) {
    switch (kind) {
      case 'album':
        final albumId = id == null ? null : MediaId.tryParse(id);
        return albumId == null ? other : AlbumPlaySource(albumId);
      case 'artist':
        final artistId = id == null ? null : MediaId.tryParse(id);
        return artistId == null ? other : ArtistPlaySource(artistId);
      case 'playlist':
        final playlistId = id == null ? null : int.tryParse(id);
        return playlistId == null || playlistId < 0 || '$playlistId' != id
            ? other
            : PlaylistPlaySource(playlistId);
      case 'liked':
        return id == null ? liked : other;
    }
    return other;
  }

  @override
  bool operator ==(Object other) =>
      other is PlaySource && other.kind == kind && other.storedId == storedId;

  @override
  int get hashCode => Object.hash(kind, storedId);

  @override
  String toString() =>
      'PlaySource(${kind.name}${storedId == null ? '' : ' $storedId'})';
}

final class AlbumPlaySource extends PlaySource {
  const AlbumPlaySource(this.albumId);

  final MediaId albumId;

  @override
  PlaySourceKind get kind => PlaySourceKind.album;

  @override
  String get storedId => albumId.value;
}

final class ArtistPlaySource extends PlaySource {
  const ArtistPlaySource(this.artistId);

  final MediaId artistId;

  @override
  PlaySourceKind get kind => PlaySourceKind.artist;

  @override
  String get storedId => artistId.value;
}

/// An app playlist (`playlists.id`).
final class PlaylistPlaySource extends PlaySource {
  const PlaylistPlaySource(this.playlistId) : assert(playlistId >= 0);

  final int playlistId;

  @override
  PlaySourceKind get kind => PlaySourceKind.playlist;

  @override
  String get storedId => '$playlistId';
}

final class LikedSongsPlaySource extends PlaySource {
  const LikedSongsPlaySource();

  @override
  PlaySourceKind get kind => PlaySourceKind.liked;

  @override
  String? get storedId => null;
}

final class OtherPlaySource extends PlaySource {
  const OtherPlaySource();

  @override
  PlaySourceKind get kind => PlaySourceKind.other;

  @override
  String? get storedId => null;
}
