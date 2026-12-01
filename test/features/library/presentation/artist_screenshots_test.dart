// WI-034 comparison screenshots of the Artist against `A-S22-Artist` and
// `B-S22-Artist` (Low Tide accent and glow, the mode's dock playing "Salt
// in the Wiring" on the Home tab, dark), with the artboard's sample content:
// Mira Solanke, 3 albums and 26 songs, "Salt in the Wiring" playing at the
// top of Popular (four songs in Simple, three in Studio, as drawn), three
// albums, and in Studio four artists under "Fans also like". Artists have
// no photos on the phone, so the pictures are album sleeves (S-22 scope).
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/library/presentation/artist_screenshots_test.dart
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/artist_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/artist_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_artist_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_artist_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import 'screenshot_support.dart';

final MediaId _miraId = MediaId.mediaStore(1);

/// Album id → the design's sample sleeve.
const Map<int, String> _sleeves = {
  1: 'lowtide',
  2: 'mix-rain',
  3: 'marine',
  4: 'nightbus',
  5: 'velvet',
  6: 'summer',
  7: 'kitchen',
};

ImageProvider? _artworkOf(MediaId albumId, {bool large = false}) {
  final id = _sleeves[int.parse(albumId.value.split(':').last)];
  return id == null ? null : SampleSleeve(id);
}

Album _album(int id, String title, int year) => Album(
  id: MediaId.mediaStore(id),
  title: title,
  artist: 'Mira Solanke',
  artistId: _miraId,
  trackCount: 8,
  year: year,
);

/// The artboard's Popular (`gen/data.js` lengths).
const List<(String, int)> _popular = [
  ('Salt in the Wiring', 222),
  ('Low Tide Radio', 245),
  ('Harbour Lights, Off', 198),
  ('Slack Water', 302),
];

List<Track> _tracks(int count) => [
  for (final (i, (title, seconds)) in _popular.take(count).indexed)
    Track(
      id: MediaId.mediaStore(1001 + i),
      uri: 'content://media/external/audio/media/${1001 + i}',
      title: title,
      artist: 'Mira Solanke',
      artistId: _miraId,
      album: 'Low Tide Radio',
      albumId: MediaId.mediaStore(1),
      duration: Duration(seconds: seconds),
      dateAdded: DateTime.utc(2026, 11, 1),
      dateModified: DateTime.utc(2026, 11, 1),
    ),
];

ArtistContent _mira(int popular) => ArtistContent(
  artist: Artist(
    id: _miraId,
    name: 'Mira Solanke',
    albumCount: 3,
    trackCount: 26,
  ),
  tracks: _tracks(4),
  popular: _tracks(popular),
  albums: [
    _album(1, 'Low Tide Radio', 2025),
    _album(2, 'Slack Water EP', 2023),
    _album(3, 'Harbour Sessions', 2021),
  ],
);

SimilarArtist _fan(int id, String name, int album) => SimilarArtist(
  Artist(id: MediaId.mediaStore(id), name: name, albumCount: 1, trackCount: 9),
  MediaId.mediaStore(album),
);

final List<SimilarArtist> _fans = [
  _fan(2, 'Juno Varela', 4),
  _fan(3, 'Riya Fontaine', 5),
  _fan(4, 'Kavya Meridian', 6),
  _fan(5, 'Asha & The Offbeats', 7),
];

final ArtistActions _actions = ArtistActions(
  onBack: () {},
  onPlay: () {},
  onShuffle: () {},
  onPlayPopular: (_) {},
  onTrackOptions: (_) {},
  onOpenAlbum: (_) {},
  onOpenArtist: (_) {},
  onToggleFollow: () {},
  onRetry: () {},
);

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('A-S22-Artist', (tester) async {
    await captureArtboard(
      tester,
      'A-S22-Artist',
      AppMode.simple,
      SimpleArtistView(
        artist: AsyncData(_mira(4)),
        artworkOf: _artworkOf,
        actions: _actions,
        currentTrackId: MediaId.mediaStore(1001),
        playing: true,
      ),
      check: () => expect(
        find.text('3 albums, 26 songs in your library'),
        findsOneWidget,
      ),
    );
  });

  testWidgets('B-S22-Artist', (tester) async {
    await captureArtboard(
      tester,
      'B-S22-Artist',
      AppMode.studio,
      StudioArtistView(
        artist: AsyncData(_mira(3)),
        artworkOf: _artworkOf,
        actions: _actions,
        following: true,
        similar: _fans,
        currentTrackId: MediaId.mediaStore(1001),
        playing: true,
      ),
      check: () => expect(find.text('Following'), findsOneWidget),
    );
  });
}
