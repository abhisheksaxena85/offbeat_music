import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';

import '../../value_equality.dart';
import 'fixtures.dart';

void main() {
  final edited = DateTime.utc(2026, 5, 1);

  TagOverride override({
    int trackId = 101,
    String? title = 'Salt in the Wires',
    String? artist = 'M. Solanke',
    String? album = 'Low Tide Radio (Deluxe)',
    int? year = 2026,
    int? trackNumber = 4,
    String? artworkPath = '/data/covers/101.jpg',
    DateTime? updatedAt,
  }) => TagOverride(
    trackId: MediaId.mediaStore(trackId),
    title: title,
    artist: artist,
    album: album,
    year: year,
    trackNumber: trackNumber,
    artworkPath: artworkPath,
    updatedAt: updatedAt ?? edited,
  );

  group('TagOverride', () {
    test('value equality covers every field', () {
      expectValueEquality(override(), override(), {
        'trackId': override(trackId: 102),
        'title': override(title: null),
        'artist': override(artist: null),
        'album': override(album: null),
        'year': override(year: null),
        'trackNumber': override(trackNumber: null),
        'artworkPath': override(artworkPath: null),
        'updatedAt': override(updatedAt: DateTime.utc(2026, 5, 2)),
      });
    });

    test('applyTo replaces the overridden fields only', () {
      final track = sampleTrack();
      final shown = override().applyTo(track);
      expect(shown.title, 'Salt in the Wires');
      expect(shown.artist, 'M. Solanke');
      expect(shown.album, 'Low Tide Radio (Deluxe)');
      expect(shown.year, 2026);
      expect(shown.trackNumber, 4);
      expect(shown.artworkPath, '/data/covers/101.jpg');
      // Untouched: identity, file facts and ids.
      expect(shown.id, track.id);
      expect(shown.uri, track.uri);
      expect(shown.albumId, track.albumId);
      expect(shown.duration, track.duration);
      expect(shown.genre, track.genre);
    });

    test('a title-only override keeps the other file tags', () {
      final track = sampleTrack();
      final titleOnly = TagOverride(
        trackId: track.id,
        title: 'Renamed',
        updatedAt: edited,
      );
      expect(titleOnly.isEmpty, isFalse);
      expect(titleOnly.applyTo(track), track.copyWith(title: 'Renamed'));
    });

    test('an empty override changes nothing', () {
      final track = sampleTrack();
      final empty = TagOverride(trackId: track.id, updatedAt: edited);
      expect(empty.isEmpty, isTrue);
      expect(empty.applyTo(track), track);
    });

    test('refuses to apply to another track', () {
      expect(
        () => override(trackId: 999).applyTo(sampleTrack()),
        throwsArgumentError,
      );
    });
  });
}
