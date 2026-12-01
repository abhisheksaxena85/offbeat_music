// Test doubles for the library scanner (WI-022): an in-memory MusicSource
// that keeps the MusicSource.scan contract, fictional tracks, and a drift
// interceptor that counts writes. No real music.
import 'dart:async';

import 'package:drift/drift.dart';
import 'package:offbeat_music/features/library/data/source/music_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

/// An in-memory [MusicSource] that follows the `MusicSource.scan` contract:
/// the items [ScanBaseline.needsRead] wants, in ascending id order, in
/// batches of [batchSize], then one [SourceScanEnd]. Each album's artwork
/// comes with the batch of its first delivered track that has a picture
/// ([pictures]).
///
/// With [generations] on it behaves like MediaStore on Android 11+: every
/// [put] gives the item the volume's next generation, and the scan end
/// carries the volume's mark. Off, it behaves like Android 10 and older.
class FakeMusicSource implements MusicSource {
  FakeMusicSource({
    Iterable<Track> tracks = const [],
    this.access = MusicAccess.granted,
    this.batchSize = 50,
    this.generations = false,
  }) : assert(batchSize > 0) {
    tracks.forEach(put);
  }

  final Map<MediaId, Track> _items = {};
  final Map<MediaId, int> _itemGenerations = {};

  /// Name of the fake's one volume.
  static const String volume = 'external_primary';

  /// Whether items carry generations and the scan end carries a mark.
  bool generations;

  /// The volume's `MediaStore.getVersion`; change it to simulate a rebuilt
  /// index.
  String version = 'v1';

  /// The volume's `MediaStore.getGeneration`.
  int generation = 0;

  /// What [checkAccess] reports.
  MusicAccess access;

  /// What [requestAccess] changes [access] to (the user's answer); null
  /// leaves it as it is.
  MusicAccess? answerOnRequest;

  int batchSize;

  /// Items the source lists but cannot read: counted as skipped by every
  /// scan (they are never stored) and listed in [SourceScanEnd].
  final Set<MediaId> unreadable = {};

  /// The picture embedded in each track's file, by track id.
  final Map<MediaId, SourceArtwork> pictures = {};
  final Map<MediaId, String> lyricsText = {};

  /// When set, the scan fails with a [MusicSourceException] instead of
  /// sending batch number [failBeforeBatch] (0-based; the end marker counts
  /// as the batch after the last one).
  int? failBeforeBatch;

  /// When false, the scan closes without a [SourceScanEnd].
  bool sendEnd = true;

  /// Awaited before each batch is sent (0-based index); lets a test pause a
  /// scan part-way.
  Future<void> Function(int batch)? beforeBatch;

  /// The baseline of every scan, in order.
  final List<ScanBaseline> baselines = [];

  /// Ids each scan delivered, in delivery order.
  final List<List<MediaId>> delivered = [];

  int checkCount = 0;
  int requestCount = 0;

  /// The items the source has now.
  List<Track> get tracks => List.unmodifiable(_items.values);

  /// Adds [track] or replaces the item with its id; the item gets the next
  /// generation, as any change to a MediaStore row does.
  void put(Track track) {
    _items[track.id] = track;
    _itemGenerations[track.id] = ++generation;
  }

  /// Removes the item with [id] (the file was deleted).
  void remove(MediaId id) {
    _items.remove(id);
    _itemGenerations.remove(id);
    generation++;
  }

  VolumeMark get _mark => VolumeMark(version: version, generation: generation);

  @override
  Future<MusicAccess> checkAccess() async {
    checkCount++;
    return access;
  }

  /// How often [openSettings] was called; it opens nothing and answers
  /// [settingsOpen].
  int openSettingsCount = 0;
  bool settingsOpen = true;

  @override
  Future<bool> openSettings() async {
    openSettingsCount++;
    return settingsOpen;
  }

  @override
  Future<MusicAccess> requestAccess() async {
    requestCount++;
    access = answerOnRequest ?? access;
    return access;
  }

  @override
  Stream<MusicSourceEvent> scan({ScanBaseline? baseline}) async* {
    final base = baseline ?? ScanBaseline.empty;
    baselines.add(base);
    if (!access.canRead) {
      throw const MusicSourceException('No access to the music library');
    }
    // Read before listing, as the real source does.
    final mark = _mark;
    final selected =
        _items.values
            .where(
              (t) => base.needsRead(
                t.id,
                t.dateModified,
                volume: generations ? volume : null,
                generation: generations ? _itemGenerations[t.id] : null,
                markNow: generations ? mark : null,
              ),
            )
            .toList()
          ..sort(
            (a, b) =>
                int.parse(a.id.sourceId).compareTo(int.parse(b.id.sourceId)),
          );
    final skipped = unreadable.length;
    final total = selected.length + skipped;
    final ids = <MediaId>[];
    delivered.add(ids);

    final batches = [
      for (var start = 0; start < selected.length; start += batchSize)
        selected.sublist(
          start,
          start + batchSize < selected.length
              ? start + batchSize
              : selected.length,
        ),
    ];
    if (batches.isEmpty && skipped > 0) batches.add(const []);
    final artworkFound = <MediaId>{};
    for (var i = 0; i < batches.length; i++) {
      await beforeBatch?.call(i);
      _maybeFail(i);
      ids.addAll(batches[i].map((t) => t.id));
      final albumArtwork = <MediaId, SourceArtwork>{};
      for (final track in batches[i]) {
        final picture = pictures[track.id];
        if (picture != null && artworkFound.add(track.albumId)) {
          albumArtwork[track.albumId] = picture;
        }
      }
      yield SourceTracks(
        batches[i],
        skipped: i == 0 ? skipped : 0,
        total: total,
        albumArtwork: albumArtwork,
      );
    }
    _maybeFail(batches.length);
    if (sendEnd) {
      yield SourceScanEnd([
        ..._items.keys,
        ...unreadable,
      ], marks: generations ? {volume: mark} : const {});
    }
  }

  void _maybeFail(int batch) {
    if (failBeforeBatch == batch) {
      throw MusicSourceException('Fake failure before batch $batch');
    }
  }

  @override
  Future<Uint8List?> artwork(MediaId trackId, ArtworkSize size) async =>
      pictures[trackId]?.bytesFor(size);

  @override
  Future<SourceLyrics> lyrics(MediaId trackId) async =>
      SourceLyrics.fromText(lyricsText[trackId]);
}

/// Base time of the fictional library; item `n` is added `n` minutes later.
final DateTime libraryStart = DateTime.utc(2026, 6, 1, 8);

/// A fictional track as a source delivers it. Ids are MediaStore-style
/// integers; album `a` belongs to artist `a ~/ 10`.
Track sourceTrack(
  int id, {
  int album = 10,
  int? artist,
  String? title,
  String? artistName,
  String? albumTitle,
  String? albumArtist,
  String? genre = 'Indie',
  int? trackNumber,
  int? year = 2025,
  String? folderPath,
  DateTime? dateAdded,
  DateTime? dateModified,
}) {
  final artistId = artist ?? album ~/ 10;
  final added = dateAdded ?? libraryStart.add(Duration(minutes: id));
  return Track(
    id: MediaId.mediaStore(id),
    uri: 'content://media/external/audio/media/$id',
    title: title ?? 'Track $id',
    artist: artistName ?? 'Artist $artistId',
    artistId: MediaId.mediaStore(artistId),
    album: albumTitle ?? 'Album $album',
    albumId: MediaId.mediaStore(album),
    albumArtist: albumArtist,
    genre: genre,
    trackNumber: trackNumber ?? id,
    discNumber: 1,
    year: year,
    duration: Duration(seconds: 120 + id),
    folderPath:
        folderPath ?? 'external_primary/Music/Artist $artistId/Album $album',
    fileName: '$id.mp3',
    mimeType: 'audio/mpeg',
    sizeBytes: 3000000 + id,
    bitrate: 192000,
    sampleRate: 44100,
    dateAdded: added,
    dateModified: dateModified ?? added,
  );
}

/// `count` tracks with ids `first…`, ten per album.
List<Track> sourceLibrary(int count, {int first = 1}) => [
  for (var id = first; id < first + count; id++)
    sourceTrack(id, album: 10 + (id - first) ~/ 10),
];

/// A fictional picture: both sizes hold [label] and the size's name.
SourceArtwork picture(String label) => SourceArtwork(
  small: Uint8List.fromList('$label small'.codeUnits),
  large: Uint8List.fromList('$label large'.codeUnits),
);

/// Counts the statements that change the database.
class WriteCounter extends QueryInterceptor {
  /// Insert, update and delete statements (each row of a batch counts).
  int statements = 0;

  /// Batches run (the scanner's unit of writing).
  int batches = 0;

  void reset() {
    statements = 0;
    batches = 0;
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) {
    batches++;
    this.statements += statements.arguments.length;
    return super.runBatched(executor, statements);
  }

  @override
  Future<int> runInsert(QueryExecutor e, String statement, List<Object?> a) {
    statements++;
    return super.runInsert(e, statement, a);
  }

  @override
  Future<int> runUpdate(QueryExecutor e, String statement, List<Object?> a) {
    statements++;
    return super.runUpdate(e, statement, a);
  }

  @override
  Future<int> runDelete(QueryExecutor e, String statement, List<Object?> a) {
    statements++;
    return super.runDelete(e, statement, a);
  }

  @override
  Future<void> runCustom(QueryExecutor e, String statement, List<Object?> a) {
    // Opening the database runs CREATE and PRAGMA statements; anything else
    // custom would be a write.
    final verb = statement.trimLeft().split(RegExp(r'\s+')).first;
    if (!const {'PRAGMA', 'CREATE'}.contains(verb.toUpperCase())) {
      statements++;
    }
    return super.runCustom(e, statement, a);
  }
}
