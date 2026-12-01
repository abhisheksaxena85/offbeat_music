// WI-034 comparison screenshots of the Album against `A-S20-Album` and
// `B-S20-Album` (Low Tide accent and glow, the mode's dock playing "Salt in
// the Wiring" on the Home tab, dark): the artboard's 390 × 844 phone (54 px
// status bar), the real layouts with the artboard's sample content (Low
// Tide Radio by Mira Solanke, 2025, its eight songs as 24-bit FLAC files,
// the first one playing), under the fade and the dock, with the bundled
// fonts and the design's sample sleeve.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/library/presentation/album_screenshots_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_album_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_album_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import 'screenshot_support.dart';

final MediaId _albumId = MediaId.mediaStore(1);
final MediaId _artistId = MediaId.mediaStore(101);

/// The artboard's tracklist (`names` in `albumBody`, lengths from
/// `gen/data.js`).
const List<(String, int)> _songs = [
  ('Salt in the Wiring', 3 * 60 + 42),
  ('Low Tide Radio', 4 * 60 + 5),
  ('Harbour Lights, Off', 3 * 60 + 18),
  ('Gulls Over the Car Park', 2 * 60 + 57),
  ('Shipping Forecast', 4 * 60 + 31),
  ('Borrowed Jacket', 3 * 60 + 26),
  ('Pier Song', 3 * 60 + 49),
  ('Slack Water', 5 * 60 + 2),
];

final List<Track> _tracks = [
  for (final (i, (title, seconds)) in _songs.indexed)
    Track(
      id: MediaId.mediaStore(1001 + i),
      uri: 'content://media/external/audio/media/${1001 + i}',
      title: title,
      artist: 'Mira Solanke',
      artistId: _artistId,
      album: 'Low Tide Radio',
      albumId: _albumId,
      trackNumber: i + 1,
      year: 2025,
      duration: Duration(seconds: seconds),
      mimeType: 'audio/flac',
      bitsPerSample: 24,
      dateAdded: DateTime.utc(2026, 11, 1),
      dateModified: DateTime.utc(2026, 11, 1),
    ),
];

final AlbumContent _lowTide = AlbumContent(
  album: Album(
    id: _albumId,
    title: 'Low Tide Radio',
    artist: 'Mira Solanke',
    artistId: _artistId,
    trackCount: 8,
    year: 2025,
  ),
  tracks: _tracks,
);

final AlbumActions _actions = AlbumActions(
  onBack: () {},
  onOpenArtist: (_) {},
  onPlay: () {},
  onShuffle: () {},
  onPlayTrack: (_) {},
  onTrackOptions: (_) {},
  onCredits: (_) {},
  onRetry: () {},
);

void main() {
  setUpAll(loadScreenshotFonts);

  for (final (artboard, mode) in const [
    ('A-S20-Album', AppMode.simple),
    ('B-S20-Album', AppMode.studio),
  ]) {
    testWidgets(artboard, (tester) async {
      final album = AsyncData<AlbumContent?>(_lowTide);
      final currentTrackId = _tracks.first.id;
      await captureArtboard(
        tester,
        artboard,
        mode,
        mode == AppMode.simple
            ? SimpleAlbumView(
                album: album,
                artwork: const SampleSleeve('lowtide'),
                actions: _actions,
                currentTrackId: currentTrackId,
                playing: true,
              )
            : StudioAlbumView(
                album: album,
                artwork: const SampleSleeve('lowtide'),
                actions: _actions,
                currentTrackId: currentTrackId,
                playing: true,
              ),
        check: () {
          expect(find.text('2025, 8 songs, 31 min'), findsOneWidget);
          if (mode == AppMode.studio) {
            expect(find.text('FLAC 24-bit'), findsOneWidget);
          }
        },
      );
    });
  }
}
