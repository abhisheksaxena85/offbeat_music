import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/features/library/data/source/wav_artists.dart';

// WI-057 (ADR-015): the regrouping of songs named by WAV tags.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> put(int id, String artist, String artistId) => db
      .into(db.tracks)
      .insert(
        TracksCompanion.insert(
          id: 'ms:$id',
          uri: 'content://media/external/audio/media/$id',
          title: 'Take $id',
          artist: artist,
          artistId: artistId,
          album: 'Harbour Session',
          albumId: 'ms:70',
          durationMs: 1000,
          dateAdded: DateTime.utc(2026, 12, 3),
          dateModified: DateTime.utc(2026, 12, 3),
          mimeType: const Value('audio/x-wav'),
        ),
      );

  Future<Map<String, String>> artistIds() async => {
    for (final row in await db.select(db.tracks).get()) row.id: row.artistId,
  };

  test('nothing named by WAV tags: nothing to do', () async {
    await put(1, 'Mira Solanke', 'ms:3');
    expect(await groupWavArtists(db), 0);
    expect(await artistIds(), {'ms:1': 'ms:3'});
  });

  test('joins the smallest id of the other songs with that exact name, '
      'else the WAV songs form wav:<smallest track id>', () async {
    await put(1, 'Mira Solanke', 'ms:3');
    await put(2, 'Mira Solanke', 'ms:5'); // Two MediaStore ids: the smallest.
    await put(20, 'Mira Solanke', 'wav:20');
    await put(31, 'Marrow & Pine', 'wav:31');
    await put(30, 'Marrow & Pine', 'wav:30');
    await put(40, 'marrow & pine', 'wav:40'); // Names match exactly.

    expect(await groupWavArtists(db), 2);

    expect(await artistIds(), {
      'ms:1': 'ms:3',
      'ms:2': 'ms:5',
      'ms:20': 'ms:3',
      'ms:31': 'wav:30',
      'ms:30': 'wav:30',
      'ms:40': 'wav:40',
    });
    // Already grouped: nothing written.
    expect(await groupWavArtists(db), 0);
  });

  test('a removed smallest song moves the group to the next one', () async {
    await put(30, 'Marrow & Pine', 'wav:30');
    await put(31, 'Marrow & Pine', 'wav:30');
    await put(32, 'Marrow & Pine', 'wav:30');
    await (db.delete(db.tracks)..where((t) => t.id.equals('ms:30'))).go();

    expect(await groupWavArtists(db), 2);
    expect(await artistIds(), {'ms:31': 'wav:31', 'ms:32': 'wav:31'});
  });

  test('a WAV song joined earlier holds the group for new WAV songs, also '
      'once the other songs are gone', () async {
    await put(20, 'Mira Solanke', 'ms:3'); // Joined in an earlier scan.
    await put(21, 'Mira Solanke', 'wav:21');

    expect(await groupWavArtists(db), 1);
    expect(await artistIds(), {'ms:20': 'ms:3', 'ms:21': 'ms:3'});
  });
}
