// WI-046 session 2: the tag editor's rules (S-53), without a widget: the
// form from a song, what an edit stores (only what differs from the file),
// empty fields, Year / Track checks, when Save and Reset apply, the file
// line, and the sleeve a song shows (`songArtwork`).
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/song_artwork.dart';
import 'package:offbeat_music/features/library/presentation/shared/tag_editor_controller.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../domain/fixtures.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final at = DateTime.utc(2026, 12, 2, 18);
  // "Salt in the Wiring" by Mira Solanke on "Low Tide Radio", track 3,
  // 2025 (fixtures.dart), as the file has it.
  final file = sampleTrack();

  TagEditorValues values({
    String? title,
    String? artist,
    String? album,
    String? year,
    String? trackNumber,
    String? artworkPath,
    String? picked,
  }) {
    final base = TagEditorValues.of(file);
    return TagEditorValues(
      title: title ?? base.title,
      artist: artist ?? base.artist,
      album: album ?? base.album,
      year: year ?? base.year,
      trackNumber: trackNumber ?? base.trackNumber,
      artworkPath: artworkPath,
      pickedArtwork: picked,
    );
  }

  TagEditorSong song([TagOverride? override]) =>
      (current: override?.applyTo(file) ?? file, file: file);

  test("the form opens with the song's values (numbers as text, none "
      'empty)', () {
    final form = TagEditorValues.of(file);
    expect(form.title, file.title);
    expect(form.artist, file.artist);
    expect(form.album, file.album);
    expect(form.year, '${file.year}');
    expect(form.trackNumber, '${file.trackNumber}');
    expect(form.hasOwnArtwork, isFalse);

    final bare = TagEditorValues.of(
      Track(
        id: MediaId.mediaStore(5),
        uri: 'content://media/external/audio/media/5',
        title: 'Untitled',
        artist: '',
        artistId: MediaId.mediaStore(1),
        album: 'Music',
        albumId: MediaId.mediaStore(2),
        duration: const Duration(minutes: 3),
        dateAdded: at,
        dateModified: at,
      ),
    );
    expect(bare.year, '');
    expect(bare.trackNumber, '');
  });

  test('an edit stores only the values that differ from the file, trimmed', () {
    final edit = values(
      title: '  Chai at Midnight ',
      year: ' 2026',
    ).overrideFor(file, at);

    expect(edit.trackId, file.id);
    expect(edit.updatedAt, at);
    expect(edit.title, 'Chai at Midnight');
    expect(edit.year, 2026);
    expect(edit.artist, isNull);
    expect(edit.album, isNull);
    expect(edit.trackNumber, isNull);
    expect(edit.artworkPath, isNull);
  });

  test("an emptied field goes back to the file's tag (no edit)", () {
    final edit = values(
      title: '   ',
      artist: '',
      year: '',
      trackNumber: '',
    ).overrideFor(file, at);

    expect(edit.isEmpty, isTrue);
  });

  test('Year takes 1 to 9999 and Track 1 to 999, digits only', () {
    for (final ok in ['1', '2025', '9999']) {
      expect(values(year: ok).yearError, isNull, reason: ok);
    }
    for (final bad in ['0', '10000', '20x5', '-5', '2 025', '٢٠٢٥']) {
      expect(values(year: bad).yearError, TagFieldError.year, reason: bad);
    }
    for (final ok in ['1', '7', '999']) {
      expect(values(trackNumber: ok).trackNumberError, isNull, reason: ok);
    }
    for (final bad in ['0', '1000', '1/12', '3.5']) {
      expect(
        values(trackNumber: bad).trackNumberError,
        TagFieldError.trackNumber,
        reason: bad,
      );
    }
    expect(values(year: '20x5').isValid, isFalse);
    expect(values(year: '').isValid, isTrue);
    expect(tagFieldErrorText(TagFieldError.year, l10n), 'Use a year like 2025');
    expect(
      tagFieldErrorText(TagFieldError.trackNumber, l10n),
      'Use a number from 1 to 999',
    );
  });

  test('Save applies when the values change what the song reads now', () {
    expect(values().changes(song()), isFalse);
    expect(values(title: 'New').changes(song()), isTrue);
    expect(values(title: '${file.title}  ').changes(song()), isFalse);
    expect(values(year: 'abc').changes(song()), isFalse);
    expect(values(picked: '/tmp/photo.jpg').changes(song()), isTrue);

    final edited = TagOverride(trackId: file.id, title: 'New', updatedAt: at);
    expect(values(title: 'New').changes(song(edited)), isFalse);
    // Back to the file's tags: a change to what it reads now.
    expect(values().changes(song(edited)), isTrue);
  });

  test('Reset applies while the values differ from the file tags', () {
    expect(values().isFileTags(file), isTrue);
    expect(values(album: 'Other').isFileTags(file), isFalse);
    expect(values(artworkPath: '/data/art.jpg').isFileTags(file), isFalse);
    expect(values(picked: '/tmp/photo.jpg').isFileTags(file), isFalse);
    expect(values(year: 'oops').isFileTags(file), isFalse);
  });

  test("a picture chosen before stays in the edit; one just picked is the "
      "song's own artwork", () {
    final chosen = values(artworkPath: '/data/track_artwork/1.jpg');
    expect(chosen.hasOwnArtwork, isTrue);
    expect(
      chosen.overrideFor(file, at).artworkPath,
      '/data/track_artwork/1.jpg',
    );

    final picked = values().withPicked('/tmp/photo.jpg');
    expect(picked.hasOwnArtwork, isTrue);
    expect(picked.pickedArtwork, '/tmp/photo.jpg');
    expect(picked.copyWith(title: 'X').pickedArtwork, '/tmp/photo.jpg');
  });

  test('the file line: name and size; the name alone; nothing without a '
      'name', () {
    expect(
      tagEditorFileLine(
        file.copyWith(
          fileName: 'chai-at-midnight-demo.flac',
          sizeBytes: 28400000,
        ),
        l10n,
      ),
      'chai-at-midnight-demo.flac, 28.4 MB',
    );
    expect(
      tagEditorFileLine(
        Track(
          id: MediaId.mediaStore(5),
          uri: 'content://media/external/audio/media/5',
          title: 'Untitled',
          artist: 'A',
          artistId: MediaId.mediaStore(1),
          album: 'B',
          albumId: MediaId.mediaStore(2),
          duration: const Duration(minutes: 3),
          dateAdded: at,
          dateModified: at,
          fileName: 'demo.mp3',
        ),
        l10n,
      ),
      'demo.mp3',
    );
  });

  test("a song's sleeve: its chosen picture, else its album's artwork", () {
    ImageProvider? album(MediaId id) => FileImage(File('/artwork/${id.value}'));

    expect(
      songArtwork(file, album),
      FileImage(File('/artwork/${file.albumId}')),
    );
    expect(
      songArtwork(
        file.copyWith(artworkPath: '/data/track_artwork/1.jpg'),
        album,
      ),
      FileImage(File('/data/track_artwork/1.jpg')),
    );
    expect(songArtwork(file, (_) => null), isNull);
  });
}
