import 'dart:typed_data';

import '../../domain/lyrics_cache_entry.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';

/// What the app may read from the phone's music library (ADR-005).
///
/// Four distinct results, so the Music access screen (WI-026) and the empty
/// or partial library states can tell the user exactly what happened.
enum MusicAccess {
  /// Every music file can be read.
  granted,

  /// Only part of the library can be read (the user chose some items).
  /// Android has no partial access for audio today; the value exists so a
  /// source that has one can report it, and the scanner treats it like
  /// [granted] for what it can see.
  limited,

  /// No access, and the library was never read.
  denied,

  /// Access was given before and has been taken away: the library holds
  /// tracks from an earlier scan that can no longer be read. The scanner
  /// keeps them (with the user's likes, playlists and edits) until access
  /// comes back.
  revoked;

  /// True when a scan can read anything.
  bool get canRead => this == granted || this == limited;
}

/// The two artwork sizes the app keeps (WI-022 scope). The source scales the
/// image down so its longer edge is at most [maxEdge] pixels; smaller images
/// are returned as they are.
enum ArtworkSize {
  /// Rows, tiles, the dock and the accent engine.
  small(256),

  /// Now Playing, album and artist headers.
  large(1024);

  const ArtworkSize(this.maxEdge);

  /// Longest edge in physical pixels.
  final int maxEdge;
}

/// An album's artwork as a scan found it: the picture embedded in one of the
/// album's files, scaled to both [ArtworkSize]s and encoded (JPEG, or the
/// file's own JPEG or PNG when it is already small enough).
final class SourceArtwork {
  const SourceArtwork({required this.small, required this.large});

  /// At most [ArtworkSize.small] pixels on the longer edge.
  final Uint8List small;

  /// At most [ArtworkSize.large] pixels on the longer edge.
  final Uint8List large;

  Uint8List bytesFor(ArtworkSize size) => switch (size) {
    ArtworkSize.small => small,
    ArtworkSize.large => large,
  };

  @override
  String toString() => 'SourceArtwork(${small.length} + ${large.length} bytes)';
}

/// Lyrics as the source found them for one track: the embedded `USLT` /
/// `LYRICS` tag, else a sidecar `.lrc` file (WI-022 scope).
final class SourceLyrics {
  const SourceLyrics._(this.kind, this.text);

  /// [raw] classified: blank or null is [none]; text with at least one LRC
  /// time tag at the start of a line (`[01:23.45]`) is
  /// [LyricsKind.synced]; anything else is [LyricsKind.plain]. Line endings
  /// become `\n` and the text is trimmed.
  factory SourceLyrics.fromText(String? raw) {
    final text = (raw ?? '').replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final trimmed = text.trim();
    if (trimmed.isEmpty) return none;
    final kind = _lrcTimeTag.hasMatch(trimmed)
        ? LyricsKind.synced
        : LyricsKind.plain;
    return SourceLyrics._(kind, trimmed);
  }

  /// The track has no lyrics.
  static const SourceLyrics none = SourceLyrics._(LyricsKind.none, '');

  // `[mm:ss]`, `[mm:ss.xx]` or `[mm:ss:xx]` at the start of a line. Metadata
  // tags such as `[ar:Mira Solanke]` have no digits and do not match.
  static final RegExp _lrcTimeTag = RegExp(
    r'^\s*\[\d{1,3}:\d{2}(?:[.:]\d{1,3})?\]',
    multiLine: true,
  );

  final LyricsKind kind;

  /// Plain text or LRC source; empty for [LyricsKind.none].
  final String text;

  @override
  bool operator ==(Object other) =>
      other is SourceLyrics && other.kind == kind && other.text == text;

  @override
  int get hashCode => Object.hash(kind, text);

  @override
  String toString() => 'SourceLyrics(${kind.name}, ${text.length} chars)';
}

/// One step of [MusicSource.scan].
sealed class MusicSourceEvent {
  const MusicSourceEvent();
}

/// A batch of items read from the source.
final class SourceTracks extends MusicSourceEvent {
  SourceTracks(
    List<Track> tracks, {
    this.skipped = 0,
    this.total,
    Map<MediaId, SourceArtwork> albumArtwork = const {},
  }) : assert(skipped >= 0),
       assert(total == null || total >= 0),
       tracks = List.unmodifiable(tracks),
       albumArtwork = Map.unmodifiable(albumArtwork);

  /// Items read and mapped, with the source's own values (no tag edits;
  /// `Track.artworkPath` null).
  final List<Track> tracks;

  /// Artwork found in this batch's files, by album id (`Track.albumId`):
  /// each album at most once per scan, from the first of its delivered
  /// tracks whose file has a picture. An album missing here and in every
  /// other batch of the scan had no picture in any delivered file.
  final Map<MediaId, SourceArtwork> albumArtwork;

  /// Items read in this batch that could not be used (missing or malformed
  /// values) and were left out.
  final int skipped;

  /// How many items (used and skipped) this scan delivers in all, when the
  /// source knows.
  final int? total;
}

/// The last event of a scan: every item the source has now, whether or not
/// this scan delivered it. Anything stored and not listed here is gone.
final class SourceScanEnd extends MusicSourceEvent {
  SourceScanEnd(
    Iterable<MediaId> presentIds, {
    Map<String, VolumeMark> marks = const {},
  }) : presentIds = Set.unmodifiable(presentIds),
       marks = Map.unmodifiable(marks);

  final Set<MediaId> presentIds;

  /// Each volume's change counter, read before the items were listed. The
  /// scanner keeps them once everything delivered is stored, and passes them
  /// back in the next [ScanBaseline]. Empty when the source has no counters
  /// (Android 10 and older).
  final Map<String, VolumeMark> marks;
}

/// A storage volume's change counter (`MediaStore.getGeneration`, Android
/// 11+): every change to an item on the volume gives it a
/// `GENERATION_MODIFIED` above the counter read before the change.
/// Generations compare only within one [version] (`MediaStore.getVersion`);
/// a new version means the volume's index was rebuilt.
final class VolumeMark {
  const VolumeMark({required this.version, required this.generation});

  final String version;
  final int generation;

  @override
  bool operator ==(Object other) =>
      other is VolumeMark &&
      other.version == version &&
      other.generation == generation;

  @override
  int get hashCode => Object.hash(version, generation);

  @override
  String toString() => 'VolumeMark($version, $generation)';
}

/// What the library already holds, so a scan reads only what changed
/// (owner review 2026-11-30: change detection by `DATE_MODIFIED`, plus
/// `GENERATION_MODIFIED` where the platform has it).
final class ScanBaseline {
  ScanBaseline({
    Map<MediaId, DateTime> dateModified = const {},
    Map<String, VolumeMark> marks = const {},
    Set<MediaId> gainUnread = const {},
  }) : dateModified = Map.unmodifiable(dateModified),
       marks = Map.unmodifiable(marks),
       gainUnread = Set.unmodifiable(gainUnread);

  /// Nothing stored: every item is read.
  static final ScanBaseline empty = ScanBaseline();

  /// `Track.dateModified` of every stored track.
  final Map<MediaId, DateTime> dateModified;

  /// The volume marks the last completed scan ended with.
  final Map<String, VolumeMark> marks;

  /// Stored tracks whose ReplayGain tags were never read (stored before
  /// schema v6, WI-042): read once more even when unchanged.
  final Set<MediaId> gainUnread;

  /// True when nothing is stored.
  bool get isEmpty => dateModified.isEmpty;

  /// Whether the item [id] must be read, from the cheap values a source lists
  /// for it: its [modified] date, and on Android 11+ the [volume] it is on,
  /// its [generation] (`GENERATION_MODIFIED`) and that volume's mark now
  /// ([markNow]).
  ///
  /// Read when the item is not stored, its ReplayGain tags were never read
  /// ([gainUnread]), or its date differs from the stored one (later or
  /// earlier: a file put back from a copy). Otherwise, when
  /// the item has a generation: read when the last scan left no mark for its
  /// volume, or the item changed since the mark (catches edits that keep the
  /// file's date, and moves). When the volume's version changed (its index
  /// was rebuilt, e.g. after a restart on some devices) generations cannot
  /// be compared, and the date alone decides, as without generations
  /// (WI-052: reading every file again took minutes with 10 000 tracks).
  /// Without generations (Android 10 and older) an item with the same date
  /// is not read; a full scan reads it.
  bool needsRead(
    MediaId id,
    DateTime modified, {
    String? volume,
    int? generation,
    VolumeMark? markNow,
  }) {
    final stored = dateModified[id];
    if (stored == null || !stored.isAtSameMomentAs(modified)) return true;
    if (gainUnread.contains(id)) return true;
    if (volume == null || generation == null) return false;
    final mark = marks[volume];
    if (mark == null || markNow == null) return true;
    if (markNow.version != mark.version) return false;
    return generation > mark.generation;
  }
}

/// The source could not do what was asked (platform error, malformed reply,
/// a scan that ended without [SourceScanEnd]).
final class MusicSourceException implements Exception {
  const MusicSourceException(this.message, [this.cause]);

  final String message;

  /// The underlying error, when there is one.
  final Object? cause;

  @override
  String toString() => cause == null
      ? 'MusicSourceException: $message'
      : 'MusicSourceException: $message ($cause)';
}

/// The phone's music library (ADR-005): Android `MediaStore` through the
/// app's own platform channel (WI-022), or a fake in tests.
///
/// The source only reads; it never writes audio files (ADR-005). Mapping,
/// batching and storage happen in Dart (`LibraryScanner`).
abstract interface class MusicSource {
  /// The current access, without asking the user.
  Future<MusicAccess> checkAccess();

  /// Asks the user for access when the platform allows asking, and returns
  /// the answer (the current access when it cannot ask).
  Future<MusicAccess> requestAccess();

  /// Opens the app's page in the phone's settings, where access can be
  /// given after it was refused (S-03, WI-026). True when it opened; the
  /// answer comes later, from [checkAccess] when the app is back.
  Future<bool> openSettings();

  /// Reads the library.
  ///
  /// Delivers every music item for which [ScanBaseline.needsRead] of
  /// [baseline] is true (every item for [ScanBaseline.empty]); it may
  /// deliver more, never less.
  ///
  /// Contract, relied on by `LibraryScanner`:
  /// - items arrive in [SourceTracks] batches, in any order;
  /// - each delivered track's file is read once more where the index lacks
  ///   something (the per-file pass): its genre when the index has no genre
  ///   column (Android 10 and older), its year when the index has none, and,
  ///   until one is found, the embedded picture of each album, delivered in
  ///   [SourceTracks.albumArtwork];
  /// - then exactly one [SourceScanEnd], then the stream closes;
  /// - failures are [MusicSourceException] errors on the stream.
  ///
  /// A scan stopped part-way loses nothing: what it did not store still
  /// differs from the stored values, and the marks are only kept after a
  /// completed scan.
  ///
  /// Only called while [checkAccess] reports `MusicAccess.canRead`.
  Stream<MusicSourceEvent> scan({ScanBaseline? baseline});

  /// The artwork embedded in the track's file, scaled to [size] and encoded
  /// (JPEG or PNG), or null when the file has none or the track is unknown.
  /// Scans deliver album artwork themselves ([SourceTracks.albumArtwork]);
  /// this reads one file on demand.
  Future<Uint8List?> artwork(MediaId trackId, ArtworkSize size);

  /// The track's lyrics, or [SourceLyrics.none] when it has none or is
  /// unknown: the embedded `USLT` / `LYRICS` tag where the platform exposes
  /// it, else a sidecar `.lrc` file with the audio file's name next to it.
  Future<SourceLyrics> lyrics(MediaId trackId);
}
