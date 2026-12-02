// WI-045 session 2: comparison render of `B-S23-Genre`: the real Studio
// view on the artboard's 390 × 844 phone with the artboard's sample content
// (the Unwind mood: three new albums, three popular songs), the Low Tide
// accent, the Tin Roof Rain glow (the genre's colour: its newest album's),
// the bundled fonts and Studio's dock on the Search tab. The editorial
// "Playlists" chip and shelf are left out (ADR-008). Written to
// docs/features/FEAT-002-flutter-app/screenshots/WI-045/ with
// --dart-define=WRITE_SCREENSHOTS=true.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_moods.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/domain/artist.dart';
import 'package:offbeat_music/features/library/domain/genre.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/presentation/shared/genre_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/genre_page.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_genre_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import 'screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-045';

/// Album id → the design's sample sleeve (`gen/data.js`); Borrowed
/// Sunlight has no sample sleeve in the app's set, so it shows the
/// placeholder.
const Map<int, String> _sleeves = {1: 'tinroof', 2: 'smallhours'};

ImageProvider? _artworkOf(MediaId albumId, {bool large = false}) {
  final id = _sleeves[int.parse(albumId.value.split(':').last)];
  return id == null ? null : SampleSleeve(id);
}

/// The artboard's albums and songs: (title, artist, length in seconds).
const List<(String, String, int)> _drawn = [
  ('Tin Roof Rain', 'Little Ember Choir', 200),
  ('Small Hours', 'Okonkwo Bell', 278),
  ('Borrowed Sunlight', 'Halden Reyes', 284),
];

GenreContent unwindSample() {
  final albums = [
    for (final (i, (title, artist, _)) in _drawn.indexed)
      Album(
        id: MediaId.mediaStore(i + 1),
        title: title,
        artist: artist,
        artistId: MediaId.mediaStore(10 + i),
        trackCount: 9,
        year: 2024,
      ),
  ];
  final tracks = [
    for (final (i, (title, artist, seconds)) in _drawn.indexed)
      Track(
        id: MediaId.mediaStore(100 + i),
        uri: 'content://media/external/audio/media/${100 + i}',
        title: title,
        artist: artist,
        artistId: MediaId.mediaStore(10 + i),
        album: title,
        albumId: MediaId.mediaStore(i + 1),
        duration: Duration(seconds: seconds),
        dateAdded: DateTime.utc(2026),
        dateModified: DateTime.utc(2026),
      ),
  ];
  return GenreContent(
    subject: const GenreMoodSubject(HomeMood.unwind),
    genres: GenreGroup(['Folk', 'Jazz']),
    songCount: 27,
    albums: albums,
    popular: tracks,
    artists: [
      for (final (i, (_, artist, _)) in _drawn.indexed)
        Artist(
          id: MediaId.mediaStore(10 + i),
          name: artist,
          albumCount: 1,
          trackCount: 9,
        ),
    ],
  );
}

/// Tin Roof Rain's glow (`design-direction.md` §2.3: `#1A2227`).
final AccentPalette _tinRoof = AccentPalette.fallback.copyWith(
  glow: const Color(0xFF1A2227),
);

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S23-Genre', (tester) async {
    void noop() {}
    await captureArtboard(
      tester,
      'B-S23-Genre',
      AppMode.studio,
      Builder(
        builder: (context) => Theme(
          data: themeWithGenreGlow(Theme.of(context), _tinRoof),
          child: StudioGenreView(
            genre: AsyncData(unwindSample()),
            artworkOf: _artworkOf,
            actions: GenreActions(
              onBack: noop,
              onPlayPopular: (_) {},
              onTrackOptions: (_) {},
              onOpenAlbum: (_) {},
              onOpenArtist: (_) {},
              onRetry: noop,
            ),
          ),
        ),
      ),
      directory: _directory,
      tab: ShellTab.search,
      check: () {
        expect(find.text('Unwind'), findsOneWidget);
        expect(find.text('Slow songs for the end of the day.'), findsOneWidget);
        expect(find.text('New albums'), findsOneWidget);
        expect(find.text('Popular songs'), findsOneWidget);
        expect(find.text('Playlists'), findsNothing);
      },
    );
  });
}
