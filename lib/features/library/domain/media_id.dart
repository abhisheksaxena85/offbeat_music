/// Where a library item comes from (ADR-005).
///
/// The prefix is stored as part of every [MediaId], so another music source
/// (for example a streaming service) can be added later as a new value here
/// without changing the ids already saved in playlists, likes or history.
enum MediaSource {
  /// Android `MediaStore`. The source id is the row's `_ID` (tracks,
  /// `ALBUM_ID` for albums, `ARTIST_ID` for artists).
  mediaStore('ms'),

  /// An album or artist made by tag edits (ADR-010, WI-046): the songs
  /// edited to one album or artist name that no unedited song has. The
  /// source id is the smallest MediaStore id among those songs.
  tag('tag'),

  /// An artist named by WAV tags that no song of another format has
  /// (ADR-015, WI-057): the WAV songs naming it. The source id is the
  /// smallest MediaStore id among those songs; a song just read holds its
  /// own id until the scan regroups it.
  wav('wav');

  const MediaSource(this.prefix);

  /// Short tag written in front of the source id, e.g. `ms` in `ms:42`.
  final String prefix;

  /// The source with [prefix], or null when no source uses it.
  static MediaSource? fromPrefix(String prefix) {
    for (final source in values) {
      if (source.prefix == prefix) return source;
    }
    return null;
  }
}

/// Stable id of a track, album or artist: a [MediaSource] prefix plus the
/// source's own id, written as `<prefix>:<sourceId>` (e.g. `ms:1234`).
///
/// It stays the same across rescans because the source id does
/// (`MediaStore` keeps `_ID` while the file exists).
final class MediaId {
  const MediaId._(this.source, this.sourceId);

  /// An id from [source]. Throws [ArgumentError] when [sourceId] is not a
  /// valid id for that source.
  factory MediaId(MediaSource source, String sourceId) {
    switch (source) {
      case MediaSource.mediaStore || MediaSource.tag || MediaSource.wav:
        final parsed = int.tryParse(sourceId);
        // Canonical decimal only, so one row has exactly one id string.
        if (parsed == null || parsed < 0 || '$parsed' != sourceId) {
          throw ArgumentError.value(
            sourceId,
            'sourceId',
            '${source.name} ids are non-negative integers without leading '
                'zeros',
          );
        }
    }
    return MediaId._(source, sourceId);
  }

  /// The id of a `MediaStore` row.
  factory MediaId.mediaStore(int id) {
    if (id < 0) {
      throw ArgumentError.value(id, 'id', 'MediaStore ids are non-negative');
    }
    return MediaId._(MediaSource.mediaStore, '$id');
  }

  /// Reads an id written by [value]. Throws [FormatException] when [text]
  /// has no known prefix or an invalid source id.
  factory MediaId.parse(String text) {
    final separator = text.indexOf(MediaId.separator);
    if (separator <= 0) {
      throw FormatException('Missing "<prefix>:" in media id', text);
    }
    final source = MediaSource.fromPrefix(text.substring(0, separator));
    if (source == null) {
      throw FormatException('Unknown media source prefix', text, 0);
    }
    try {
      return MediaId(source, text.substring(separator + 1));
    } on ArgumentError catch (error) {
      throw FormatException('${error.message}', text, separator + 1);
    }
  }

  /// Like [MediaId.parse], but returns null instead of throwing.
  static MediaId? tryParse(String text) {
    try {
      return MediaId.parse(text);
    } on FormatException {
      return null;
    }
  }

  /// Separates the prefix from the source id.
  static const String separator = ':';

  final MediaSource source;

  /// The id inside [source], as text.
  final String sourceId;

  /// The stored form, `<prefix>:<sourceId>`.
  String get value => '${source.prefix}$separator$sourceId';

  @override
  bool operator ==(Object other) =>
      other is MediaId && other.source == source && other.sourceId == sourceId;

  @override
  int get hashCode => Object.hash(source, sourceId);

  @override
  String toString() => value;
}
