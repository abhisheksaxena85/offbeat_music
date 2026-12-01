// A seeded library for the listing tests (WI-023, AC1): 240 fictional
// tracks on 24 albums by 8 artists, with plays, likes, playlists, a tag
// override and the same relative folder on two storage volumes. No real
// music; names are made up in the style of the design's sample library.
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/domain/track.dart';

/// Artist names by artist number (1–8). Mixed case and an accented initial,
/// so A–Z order must fold both.
const List<String> seedArtists = [
  'Mira Solanke',
  'Juno Varela',
  'Brass Monsoon',
  'The Slow Tuesdays',
  'Élan Vital',
  'okonkwo bell',
  'Halden Reyes',
  'Little Ember Choir',
];

/// Album titles by album index (0–23); album k is by artist k ~/ 3 + 1.
const List<String> seedAlbums = [
  'Low Tide Radio',
  'Slack Water EP',
  'Harbour Sessions',
  'Night Bus to Nowhere',
  'Glass Elevator',
  'Paper Moons',
  'Second Summer',
  'Copper Kettle',
  'Monsoon Letters',
  'Paper Lanterns',
  'Tuesday Again',
  'Quiet Hours',
  'Écume',
  'Velvet Static',
  'Marine Drive',
  'Small Hours',
  'kitchen dancing',
  'Borrowed Sunlight',
  'Windowseat',
  'Loose Change',
  'Tin Roof Rain',
  'Chai at Midnight',
  'Demos',
  'Lantern Field',
];

const List<String> _words = [
  'Salt',
  'harbour',
  'Ember',
  'Static',
  'Óvalo',
  'Drift',
  'lantern',
  'Rain',
  'Copper',
  'Velvet',
  'Arcade',
  'Zephyr',
  'Quay',
];

/// Genre of album k: four genres in turn; album 7 has no genre tag.
String? seedGenreOf(int album) =>
    album == 7 ? null : const ['Indie', 'Jazz', 'Ambient', 'Folk'][album % 4];

/// The card volume used by the seed (a MediaStore volume id).
const String seedCard = '0b11-1d24';

/// The day the seed's first album was added; album k is added k days later.
final DateTime seedStart = DateTime.utc(2026, 1, 1, 8);

MediaId seedArtistId(int artist) => MediaId.mediaStore(artist);
MediaId seedAlbumId(int album) => MediaId.mediaStore(101 + album);
MediaId seedTrackId(int album, int n) =>
    MediaId.mediaStore(1001 + album * 10 + n);

/// Track n (0–9) of album k as the source has it.
Track seedTrack(int album, int n) {
  final artist = album ~/ 3 + 1;
  final id = seedTrackId(album, n);
  final number = album * 10 + n + 1;
  // Album 2: odd tracks have no number. Album 3: tracks 5–9 are disc 2,
  // numbered 1–5 again.
  final unnumbered = album == 2 && n.isOdd;
  final disc = album == 3 ? (n < 5 ? 1 : 2) : null;
  final trackNumber = unnumbered
      ? null
      : (album == 3 && n >= 5 ? n - 4 : n + 1);
  final title = '${_words[(album * 7 + n * 3) % _words.length]} No. $number';
  return Track(
    id: id,
    uri: 'content://media/external/audio/media/${id.sourceId}',
    title: title,
    artist: seedArtists[artist - 1],
    artistId: seedArtistId(artist),
    album: seedAlbums[album],
    albumId: seedAlbumId(album),
    genre: seedGenreOf(album),
    trackNumber: trackNumber,
    discNumber: disc,
    year: album == 5 ? null : 2010 + album,
    duration: Duration(seconds: 150 + number),
    folderPath: seedFolderOf(album, n),
    fileName: '${(n + 1).toString().padLeft(2, '0')} $title.flac',
    mimeType: 'audio/flac',
    dateAdded: seedStart.add(Duration(days: album, minutes: n)),
    dateModified: seedStart.add(Duration(days: album, minutes: n)),
  );
}

/// Folder of track n of album k. Album 22 ("Demos") is split between
/// `Music/Demos` on internal storage and the same relative path on the card;
/// album 23 is on the card only.
String seedFolderOf(int album, int n) {
  final artist = seedArtists[album ~/ 3];
  if (album == 22) {
    return '${n < 5 ? 'external_primary' : seedCard}/Music/Demos';
  }
  final volume = album == 23 ? seedCard : 'external_primary';
  return '$volume/Music/$artist/${seedAlbums[album]}';
}

/// Every seeded track, as the source has it.
final List<Track> seedTracks = [
  for (var album = 0; album < 24; album++)
    for (var n = 0; n < 10; n++) seedTrack(album, n),
];

/// Plays: (album, track, how many, minutes after [seedPlaysStart] of the
/// last one). Track 3/2 is played last; 0/0 most often.
const List<(int, int, int, int)> seedPlays = [
  (0, 0, 5, 100),
  (0, 1, 3, 200),
  (6, 4, 4, 300),
  (6, 5, 1, 50),
  (12, 9, 2, 400),
  (3, 2, 1, 500),
  (20, 0, 3, 10),
];

final DateTime seedPlaysStart = DateTime.utc(2026, 6, 1, 12);

/// Liked tracks; the last one is not in the library.
final List<String> seedLikes = [
  seedTrackId(0, 0).value,
  seedTrackId(4, 4).value,
  seedTrackId(9, 1).value,
  seedTrackId(23, 9).value,
  'ms:99999',
];

/// Title given by a tag edit to track 10/9 ("Aardvark Lullaby": first A–Z).
const String seedOverrideTitle = 'Aardvark Lullaby';

/// Playlists: name, created (days after 2026-02-01), updated (days after),
/// entries, smart.
const List<(String, int, int, int, bool)> seedPlaylists = [
  ('Monday, gently', 1, 5, 4, false),
  ('Long drive', 2, 2, 2, false),
  ('rain on the window', 3, 3, 0, false),
  ('Late shift', 4, 6, 0, true),
];

/// An in-memory database holding the seeded library. Collections (albums,
/// artists, genres, folders) are derived from the tracks the way the scanner
/// derives them. Widget tests pass [closeStreamsSynchronously] so watched
/// queries leave no drift timer behind when a screen goes (WI-030).
Future<AppDatabase> openSeededLibrary({
  bool closeStreamsSynchronously = false,
}) async {
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: closeStreamsSynchronously,
    ),
  );
  final rows = [for (final track in seedTracks) trackRowFor(track)];
  final collections = LibraryCollections.of(rows);
  await db.batch((batch) {
    batch.insertAll(db.tracks, rows);
    batch.insertAll(db.albums, collections.albums.values);
    batch.insertAll(db.artists, collections.artists.values);
    batch.insertAll(db.genres, collections.genres.values);
    batch.insertAll(db.folders, collections.folders.values);
    for (final (album, n, count, lastMinute) in seedPlays) {
      for (var i = 0; i < count; i++) {
        batch.insert(
          db.playEvents,
          PlayEventsCompanion.insert(
            trackId: seedTrackId(album, n).value,
            playedAt: seedPlaysStart.add(Duration(minutes: lastMinute - i)),
            listenedMs: 60000,
          ),
        );
      }
    }
    for (final (i, trackId) in seedLikes.indexed) {
      batch.insert(
        db.likes,
        LikesCompanion.insert(
          trackId: trackId,
          likedAt: seedPlaysStart.add(Duration(hours: i)),
        ),
      );
    }
  });
  final playlistStart = DateTime.utc(2026, 2, 1);
  var entryTrack = 0;
  for (final (name, created, updated, entries, smart) in seedPlaylists) {
    final id = await db
        .into(db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: name,
            isSmart: Value(smart),
            createdAt: playlistStart.add(Duration(days: created)),
            updatedAt: playlistStart.add(Duration(days: updated)),
          ),
        );
    for (var position = 0; position < entries; position++) {
      await db
          .into(db.playlistEntries)
          .insert(
            PlaylistEntriesCompanion.insert(
              playlistId: id,
              trackId: seedTracks[entryTrack++].id.value,
              position: position,
              addedAt: playlistStart,
            ),
          );
    }
  }
  await DriftTrackRepository(db).saveOverride(
    TagOverride(
      trackId: seedTrackId(10, 9),
      title: seedOverrideTitle,
      updatedAt: seedPlaysStart,
    ),
  );
  return db;
}
