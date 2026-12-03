import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../domain/folder_tree.dart';
import '../../domain/media_id.dart';
import '../../domain/replay_gain.dart';
import '../../domain/track.dart';
import 'music_source.dart';

/// The phone's music library through the app's own Android plugin
/// (`MusicLibraryPlugin.kt`, ADR-005): `MediaStore.Audio`, read only.
///
/// The plugin stays thin: it answers plain values; choosing what to read,
/// mapping and paging happen here. Channel `offbeat/music_library`:
///
/// | Method | Arguments | Answer |
/// |---|---|---|
/// | `checkAccess` | — | `'granted'` or `'denied'` |
/// | `requestAccess` | — | the same, after the system dialog (if shown) |
/// | `openSettings` | — | `true` when the app's page in the phone's settings opened (WI-026) |
/// | `listItems` | `maxSdk`? | every music item, cheap columns only: `ids`, `dateModified` (seconds) as `Int64List`; `volumes` (names) and `volumeIndex` (`Int32List`, per item) on API 29+; `generations` (`Int64List`, `GENERATION_MODIFIED`) and `marks` (volume → `{version, generation}`, read before the listing) on API 30+ |
/// | `readItems` | `ids` (`Int64List`), `maxSdk`? | one map per item still present (keys in [trackFromMediaStore]) |
/// | `readFiles` | `ids` (`Int64List`); `genre`, `year` and `gain` (`Int64List`, the ids whose genre / year / ReplayGain tags are wanted; `gain` WI-042); `wav` (`Int64List`, WI-057: the ids of WAV files, whose RIFF `LIST`/`INFO` and `id3 ` tags are read first; absent: none); `artworkGroups` (`Int64List`, per id: a group, here the album id, or -1 for no picture; once a file of a group gave a picture, the group's other files are not asked); `sizes` (`Int32List`, longest edges) | the per-file pass with `MediaMetadataRetriever`: one map per id that gave something, `{id, genre?, year?, gain?, wav?, artwork?}` (`year`: the year tag, else the date tag, as text; `gain`: the ReplayGain tag texts keyed `trackGain`, `trackPeak`, `albumGain`, `albumPeak`, `r128TrackGain`, `r128AlbumGain`, read from the file's bytes; `wav`: a WAV file's tag texts keyed `title`, `artist`, `album`, `albumArtist`, `genre`, `year`, `track`, `disc`, the ID3 chunk's over INFO's, see [applyWavTags]), `artwork` one encoded image (`Uint8List`) per size, in order (for a WAV file its `APIC` picture) |
/// | `readLyrics` | `id` | the text of the sidecar `.lrc` file next to the item's file, or null |
///
/// `maxSdk` (only from [MediaStoreMusicSource.emulateSdk]) makes the plugin
/// read the columns of that platform level, so the Android 10-and-older path
/// can be run on a newer device.
///
/// Errors arrive as `PlatformException` (`noAccess`, `queryFailed`) and are
/// turned into [MusicSourceException].
class MediaStoreMusicSource implements MusicSource {
  MediaStoreMusicSource({
    MethodChannel? channel,
    this.pageSize = 250,
    this.fileChunk = 50,
    this.emulateSdk,
  }) : assert(pageSize > 0 && pageSize <= 500),
       assert(fileChunk > 0),
       assert(emulateSdk == null || emulateSdk >= 24),
       _channel = channel ?? const MethodChannel(channelName);

  /// Name of the plugin's method channel.
  static const String channelName = 'offbeat/music_library';

  final MethodChannel _channel;

  /// Items per `readItems` call (and per [SourceTracks] batch). At most 500,
  /// so the plugin's `IN (...)` list stays within SQLite's limits.
  final int pageSize;

  /// Files per `readFiles` call, so one answer carries a bounded number of
  /// pictures.
  final int fileChunk;

  /// For the device harness only: read MediaStore as on this (lower)
  /// platform level, e.g. 29 for no `GENRE` column and no generations, 28
  /// for folders from file paths. Null in the app.
  final int? emulateSdk;

  Map<String, Object?> get _sdkArgument =>
      emulateSdk == null ? const {} : {'maxSdk': emulateSdk};

  @override
  Future<MusicAccess> checkAccess() => _access('checkAccess');

  @override
  Future<MusicAccess> requestAccess() => _access('requestAccess');

  @override
  Future<bool> openSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openSettings') ?? false;
    } on PlatformException catch (e) {
      throw MusicSourceException('Could not open the settings', e);
    }
  }

  Future<MusicAccess> _access(String method) async {
    final answer = await _invoke<String>(method);
    return switch (answer) {
      'granted' => MusicAccess.granted,
      'denied' => MusicAccess.denied,
      _ => throw MusicSourceException('Unknown access answer "$answer"'),
    };
  }

  @override
  Stream<MusicSourceEvent> scan({ScanBaseline? baseline}) async* {
    final base = baseline ?? ScanBaseline.empty;
    final listing = _Listing.parse(
      await _invoke<Map<Object?, Object?>>('listItems', _sdkArgument),
    );

    final wanted = <int>[];
    for (var i = 0; i < listing.ids.length; i++) {
      final volume = listing.volumeOf(i);
      if (base.needsRead(
        MediaId.mediaStore(listing.ids[i]),
        _fromSeconds(listing.dateModified[i]),
        volume: volume,
        generation: listing.generations?[i],
        markNow: volume == null ? null : listing.marks[volume],
      )) {
        wanted.add(listing.ids[i]);
      }
    }

    // Albums whose artwork this scan found already.
    final artworkFound = <MediaId>{};
    for (var start = 0; start < wanted.length; start += pageSize) {
      final end = start + pageSize < wanted.length
          ? start + pageSize
          : wanted.length;
      final page = wanted.sublist(start, end);
      final rows = await _invoke<List<Object?>>('readItems', {
        'ids': Int64List.fromList(page),
        ..._sdkArgument,
      });
      final tracks = <Track>[];
      final genreFromFile = <MediaId>{};
      final yearFromFile = <MediaId>{};
      for (final row in rows) {
        if (row is! Map) continue;
        final track = trackFromMediaStore(row);
        if (track == null) continue;
        tracks.add(track);
        // No `genre` key: the platform has no GENRE column (API 24–29). On
        // API 30+ MediaStore reads the same tag as MediaMetadataRetriever,
        // so a null there means the file has none.
        if (track.genre == null && !row.containsKey('genre')) {
          genreFromFile.add(track.id);
        }
        // MediaStore leaves YEAR empty for the Vorbis DATE comment (FLAC,
        // OGG); the retriever reads it.
        if (track.year == null) yearFromFile.add(track.id);
      }
      final albumArtwork = await _readFiles(
        tracks,
        genreFromFile,
        yearFromFile,
        artworkFound,
      );
      // Rows that could not be mapped, and items deleted since the listing.
      yield SourceTracks(
        tracks,
        skipped: page.length - tracks.length,
        total: wanted.length,
        albumArtwork: albumArtwork,
      );
    }

    yield SourceScanEnd([
      for (final id in listing.ids) MediaId.mediaStore(id),
    ], marks: listing.marks);
  }

  // The per-file pass over [tracks] (see `MusicSource.scan`): fills in the
  // genre of the tracks in [genreFromFile], the year of those in
  // [yearFromFile] and the ReplayGain tags of every track (WI-042: no
  // MediaStore column has them) in place, and returns the artwork of the albums not in
  // [artworkFound] yet, adding them to it.
  Future<Map<MediaId, SourceArtwork>> _readFiles(
    List<Track> tracks,
    Set<MediaId> genreFromFile,
    Set<MediaId> yearFromFile,
    Set<MediaId> artworkFound,
  ) async {
    final albumArtwork = <MediaId, SourceArtwork>{};
    final indexOf = {for (var i = 0; i < tracks.length; i++) tracks[i].id: i};
    // Every track is opened for its ReplayGain tags.
    final wanted = tracks;
    for (var start = 0; start < wanted.length; start += fileChunk) {
      final end = start + fileChunk < wanted.length
          ? start + fileChunk
          : wanted.length;
      // Albums found by an earlier chunk are not asked again (below).
      final chunk = wanted.sublist(start, end);
      final answers = await _invoke<List<Object?>>('readFiles', {
        'ids': Int64List.fromList([for (final t in chunk) _sourceId(t.id)]),
        'genre': Int64List.fromList([
          for (final t in chunk)
            if (genreFromFile.contains(t.id)) _sourceId(t.id),
        ]),
        'year': Int64List.fromList([
          for (final t in chunk)
            if (yearFromFile.contains(t.id)) _sourceId(t.id),
        ]),
        'gain': Int64List.fromList([for (final t in chunk) _sourceId(t.id)]),
        'wav': Int64List.fromList([
          for (final t in chunk)
            if (isWavFile(t)) _sourceId(t.id),
        ]),
        'artworkGroups': Int64List.fromList([
          for (final t in chunk)
            artworkFound.contains(t.albumId) ? -1 : _sourceId(t.albumId),
        ]),
        'sizes': Int32List.fromList([
          for (final size in ArtworkSize.values) size.maxEdge,
        ]),
      });
      for (final answer in answers) {
        final file = _FileAnswer.parse(answer, ArtworkSize.values.length);
        final index = indexOf[MediaId.mediaStore(file.id)];
        if (index == null) continue;
        final track = tracks[index];
        tracks[index] = applyWavTags(
          track.copyWith(
            genre: genreFromFile.contains(track.id) ? file.genre : null,
            year: yearFromFile.contains(track.id) ? file.year : null,
            replayGain: file.gain,
          ),
          file.wav,
        );
        final pictures = file.artwork;
        if (pictures != null && artworkFound.add(track.albumId)) {
          albumArtwork[track.albumId] = SourceArtwork(
            small: pictures[ArtworkSize.small.index],
            large: pictures[ArtworkSize.large.index],
          );
        }
      }
    }
    return albumArtwork;
  }

  @override
  Future<Uint8List?> artwork(MediaId trackId, ArtworkSize size) async {
    if (trackId.source != MediaSource.mediaStore) return null;
    final answers = await _invoke<List<Object?>>('readFiles', {
      'ids': Int64List.fromList([_sourceId(trackId)]),
      'genre': Int64List(0),
      'year': Int64List(0),
      'gain': Int64List(0),
      // A WAV file's picture is in its id3 chunk (WI-057); any other file
      // costs the plugin a 12-byte read to tell.
      'wav': Int64List.fromList([_sourceId(trackId)]),
      'artworkGroups': Int64List.fromList([0]),
      'sizes': Int32List.fromList([size.maxEdge]),
    });
    for (final answer in answers) {
      final file = _FileAnswer.parse(answer, 1);
      if (file.id == _sourceId(trackId)) return file.artwork?.single;
    }
    return null;
  }

  /// Android exposes no embedded lyrics tag (neither MediaStore nor
  /// `MediaMetadataRetriever` has one), so only the sidecar `.lrc` is read.
  @override
  Future<SourceLyrics> lyrics(MediaId trackId) async {
    if (trackId.source != MediaSource.mediaStore) return SourceLyrics.none;
    final text = await _invoke<String?>('readLyrics', {
      'id': _sourceId(trackId),
    });
    return SourceLyrics.fromText(text);
  }

  static int _sourceId(MediaId id) => int.parse(id.sourceId);

  Future<T> _invoke<T>(String method, [Object? arguments]) async {
    final Object? answer;
    try {
      answer = await _channel.invokeMethod<Object?>(method, arguments);
    } on PlatformException catch (error) {
      throw MusicSourceException(
        error.code == 'noAccess'
            ? 'No access to the music library'
            : 'The music library could not be read',
        error,
      );
    } on MissingPluginException catch (error) {
      throw MusicSourceException('The music library plugin is missing', error);
    }
    if (answer is! T) {
      throw MusicSourceException('Malformed answer to $method');
    }
    return answer;
  }
}

/// One `readFiles` answer.
final class _FileAnswer {
  _FileAnswer(
    this.id,
    this.genre,
    this.year,
    this.gain,
    this.wav,
    this.artwork,
  );

  /// [sizes]: how many pictures an `artwork` list must hold.
  factory _FileAnswer.parse(Object? answer, int sizes) {
    try {
      final map = answer! as Map<Object?, Object?>;
      final pictures = map['artwork'] as List<Object?>?;
      if (pictures != null && pictures.length != sizes) {
        throw const FormatException('Wrong number of pictures');
      }
      final year = _yearAtStart.firstMatch(_text(map, 'year') ?? '');
      final gainTags = map['gain'] as Map<Object?, Object?>?;
      final wavTags = map['wav'] as Map<Object?, Object?>?;
      return _FileAnswer(
        map['id']! as int,
        _text(map, 'genre'),
        year == null ? null : int.parse(year.group(0)!),
        gainTags == null
            ? null
            : ReplayGain.fromTags({
                for (final MapEntry(:key, :value) in gainTags.entries)
                  key! as String: value as String?,
              }),
        wavTags == null
            ? const {}
            : {
                for (final MapEntry(:key, :value) in wavTags.entries)
                  key! as String: value! as String,
              },
        pictures == null ? null : [for (final p in pictures) p! as Uint8List],
      );
    } on Object catch (error) {
      if (error is! TypeError && error is! FormatException) rethrow;
      throw MusicSourceException('Malformed answer to readFiles', error);
    }
  }

  final int id;
  final String? genre;

  /// The year tag, else the year a date tag starts with (`2001`,
  /// `20010101T000000.000Z`).
  final int? year;

  /// The file's ReplayGain tags; null when the file gave none (copyWith
  /// then keeps [ReplayGain.none]).
  final ReplayGain? gain;

  /// A WAV file's tag texts (WI-057); empty for other files.
  final Map<String, String> wav;
  final List<Uint8List>? artwork;
}

/// Whether [track] is a WAV file (WI-057), by its MIME type or else its
/// file name; the plugin checks the file's own header too.
bool isWavFile(Track track) {
  final mime = track.mimeType?.toLowerCase();
  if (mime != null && _wavMimeTypes.contains(mime)) return true;
  return track.fileName?.toLowerCase().endsWith('.wav') ?? false;
}

const Set<String> _wavMimeTypes = {
  'audio/x-wav',
  'audio/wav',
  'audio/wave',
  'audio/vnd.wave',
};

/// [track] with a WAV file's tag texts [tags] (keys of `readFiles`' `wav`)
/// over MediaStore's and the retriever's values (WI-057): a blank or
/// unreadable value keeps the one [track] has. An artist other than the
/// one MediaStore gave gets the provisional artist id `wav:<track's id>`,
/// which the scan then regroups by name (ADR-015, `groupWavArtists`).
/// Track and disc read their leading number (`3/12` → 3), the year the four
/// digits it starts with (`2019-04-02` → 2019).
Track applyWavTags(Track track, Map<String, String> tags) {
  if (tags.isEmpty) return track;
  String? text(String key) {
    final value = tags[key]?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  int? number(String key) {
    final value = _leadingInt(text(key));
    return value == null || value <= 0 ? null : value;
  }

  final artist = text('artist');
  final newArtist = artist != null && artist != track.artist;
  final albumArtist = text('albumArtist');
  final year = _yearAtStart.firstMatch(text('year') ?? '');
  return track.copyWith(
    title: text('title'),
    artist: artist,
    artistId: newArtist ? MediaId(MediaSource.wav, track.id.sourceId) : null,
    album: text('album'),
    // `Track.albumArtist` is kept only when it differs from the artist.
    albumArtist: albumArtist == (artist ?? track.artist) ? null : albumArtist,
    genre: text('genre'),
    trackNumber: number('track'),
    discNumber: number('disc'),
    year: year == null ? null : int.parse(year.group(0)!),
  );
}

// Four digits, not 0000, at the start.
final RegExp _yearAtStart = RegExp(r'^(?!0000)\d{4}');

/// The cheap listing of every music item (`listItems`).
final class _Listing {
  _Listing(
    this.ids,
    this.dateModified,
    this.volumes,
    this.volumeIndex,
    this.generations,
    this.marks,
  );

  factory _Listing.parse(Map<Object?, Object?> map) {
    try {
      final ids = map['ids']! as List<int>;
      final dates = map['dateModified']! as List<int>;
      final volumes = [
        for (final name in (map['volumes'] as List<Object?>?) ?? const [])
          name! as String,
      ];
      final volumeIndex = map['volumeIndex'] as List<int>?;
      final generations = map['generations'] as List<int>?;
      final marks = <String, VolumeMark>{
        for (final MapEntry(:key, :value)
            in ((map['marks'] as Map<Object?, Object?>?) ?? const {}).entries)
          key! as String: _markOf(value! as Map<Object?, Object?>),
      };
      if (dates.length != ids.length ||
          (volumeIndex != null && volumeIndex.length != ids.length) ||
          (generations != null && generations.length != ids.length) ||
          (volumeIndex?.any((i) => i < 0 || i >= volumes.length) ?? false) ||
          ids.any((id) => id < 0)) {
        throw const FormatException('Lists do not match');
      }
      return _Listing(ids, dates, volumes, volumeIndex, generations, marks);
    } on Object catch (error) {
      if (error is! TypeError && error is! FormatException) rethrow;
      throw MusicSourceException('Malformed answer to listItems', error);
    }
  }

  static VolumeMark _markOf(Map<Object?, Object?> map) => VolumeMark(
    version: map['version']! as String,
    generation: map['generation']! as int,
  );

  final List<int> ids;

  /// Seconds since the epoch.
  final List<int> dateModified;
  final List<String> volumes;
  final List<int>? volumeIndex;
  final List<int>? generations;
  final Map<String, VolumeMark> marks;

  String? volumeOf(int item) {
    final index = volumeIndex?[item];
    return index == null ? null : volumes[index];
  }
}

/// A `readItems` row as a [Track], or null when it lacks a value the app
/// cannot do without (id, artist id, album id, a title or file name). The
/// row's keys, from `MediaStore.Audio.Media` (null or absent when the
/// platform does not have the column):
///
/// `id`, `uri`, `title`, `displayName`, `artist`, `artistId`, `album`,
/// `albumId`, `albumArtist` (API 30+), `genre` (API 30+; below that the
/// scan reads it from the file), `track`
/// (`TRACK`: disc × 1000 + number), `discNumber` (API 30+, text such as
/// `1/2`), `year`, `duration` (ms), `volume` and `relativePath` (API 29+),
/// `data` (the
/// file path, API 28 and older), `mimeType`, `size`, `bitrate` (API 30+),
/// `sampleRate` and `bitsPerSample` (API 36+), `dateAdded` and
/// `dateModified` (seconds).
///
/// MediaStore's `<unknown>` counts as missing. A missing artist or album is
/// stored blank (screens show their own placeholder); a missing title falls
/// back to the file name without its extension; an unknown duration is zero
/// (the player learns it when the file is opened).
Track? trackFromMediaStore(Map<Object?, Object?> row) {
  final id = _int(row, 'id');
  final artistId = _int(row, 'artistId');
  final albumId = _int(row, 'albumId');
  final uri = _text(row, 'uri');
  if (id == null || id < 0 || uri == null) return null;
  if (artistId == null || artistId < 0 || albumId == null || albumId < 0) {
    return null;
  }
  final fileName = _text(row, 'displayName');
  final title = _text(row, 'title') ?? _withoutExtension(fileName);
  if (title == null) return null;

  final artist = _text(row, 'artist') ?? '';
  final albumArtist = _text(row, 'albumArtist');
  final track = _int(row, 'track');
  final trackNumber = track == null || track % 1000 == 0 ? null : track % 1000;
  final discNumber =
      _leadingInt(_text(row, 'discNumber')) ??
      (track != null && track >= 1000 ? track ~/ 1000 : null);
  final duration = _int(row, 'duration');
  final year = _int(row, 'year');
  final dateModified = _fromSeconds(_int(row, 'dateModified') ?? 0);
  final dateAdded = _int(row, 'dateAdded');

  return Track(
    id: MediaId.mediaStore(id),
    uri: uri,
    title: title,
    artist: artist,
    artistId: MediaId.mediaStore(artistId),
    album: _text(row, 'album') ?? '',
    albumId: MediaId.mediaStore(albumId),
    // `Track.albumArtist` is kept only when it differs from the artist.
    albumArtist: albumArtist == artist ? null : albumArtist,
    genre: _text(row, 'genre'),
    trackNumber: trackNumber,
    discNumber: discNumber == 0 ? null : discNumber,
    year: year == null || year <= 0 ? null : year,
    duration: Duration(
      milliseconds: duration == null || duration < 0 ? 0 : duration,
    ),
    folderPath: row.containsKey('relativePath')
        ? folderOnVolume(_text(row, 'volume'), _text(row, 'relativePath'))
        : folderFromFilePath(_text(row, 'data')),
    fileName: fileName,
    mimeType: _text(row, 'mimeType'),
    sizeBytes: _positive(row, 'size'),
    bitrate: _positive(row, 'bitrate'),
    sampleRate: _positive(row, 'sampleRate'),
    bitsPerSample: _positive(row, 'bitsPerSample'),
    dateAdded: dateAdded == null ? dateModified : _fromSeconds(dateAdded),
    dateModified: dateModified,
  );
}

/// MediaStore's volume name for the phone's own shared storage.
const String primaryVolume = StorageVolume.internalId;

/// The folder of an item in the form `Folder.path` uses: its storage volume
/// (`VOLUME_NAME`) on top, then its `RELATIVE_PATH` without the trailing
/// slash: `external_primary` + `Music/Mira Solanke/` →
/// `external_primary/Music/Mira Solanke`; a memory card's volume is its
/// name, e.g. `1234-abcd`. A file at the top of a volume is in the volume's
/// folder. A missing volume counts as [primaryVolume].
String folderOnVolume(String? volume, String? relativePath) {
  final top = volume ?? primaryVolume;
  final rest = (relativePath ?? '').replaceAll(RegExp(r'^/+|/+$'), '');
  return rest.isEmpty ? top : '$top/$rest';
}

/// The folder of a file path from `DATA` (API 28 and older) in the same form
/// as [folderOnVolume]: `/storage/emulated/0/Music/A/x.mp3` →
/// `external_primary/Music/A`, `/storage/1234-ABCD/Albums/x.flac` →
/// `1234-abcd/Albums` (MediaStore names a card's volume by its id in lower
/// case). Null for a path outside `/storage` and `/sdcard`.
String? folderFromFilePath(String? path) {
  if (path == null) return null;
  final match = _volumePath.firstMatch(path);
  if (match == null) return null;
  final volume = match.group(1)?.toLowerCase() ?? primaryVolume;
  final rest = match.group(2)!;
  final slash = rest.lastIndexOf('/');
  return folderOnVolume(volume, slash <= 0 ? null : rest.substring(0, slash));
}

// `/storage/emulated/<user>/…` or `/sdcard/…` (the phone's storage), or
// `/storage/<volume>/…` (group 1: a memory card or USB drive).
final RegExp _volumePath = RegExp(
  r'^(?:/storage/emulated/\d+|/sdcard|/storage/(?!emulated/)([^/]+))/(.+)$',
);

DateTime _fromSeconds(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);

int? _int(Map<Object?, Object?> row, String key) {
  final value = row[key];
  return value is int ? value : null;
}

int? _positive(Map<Object?, Object?> row, String key) {
  final value = _int(row, key);
  return value == null || value <= 0 ? null : value;
}

// Trimmed text; null when absent, blank or MediaStore's `<unknown>`.
String? _text(Map<Object?, Object?> row, String key) {
  final value = row[key];
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty || trimmed == '<unknown>' ? null : trimmed;
}

String? _withoutExtension(String? fileName) {
  if (fileName == null) return null;
  final dot = fileName.lastIndexOf('.');
  final base = (dot > 0 ? fileName.substring(0, dot) : fileName).trim();
  return base.isEmpty ? null : base;
}

int? _leadingInt(String? text) {
  final match = text == null ? null : RegExp(r'^\d+').firstMatch(text);
  return match == null ? null : int.parse(match.group(0)!);
}
