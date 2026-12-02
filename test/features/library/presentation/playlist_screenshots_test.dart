// WI-035 comparison screenshots of the Playlist against `A-S21-Playlist`
// and `B-S21-Playlist` (Low Tide accent, the mode's dock playing "Salt in
// the Wiring" on the Home tab, dark): the artboard's 390 × 844 phone (54 px
// status bar), the real layouts with the artboard's sample content
// ("Monday, gently", "Made for you", its cover the design's `mix-monday`
// sleeve, 24 songs of 1 hr 32 min: the artboard's eight first, with their
// sleeves, artists and lengths from `gen/data.js`), under the fade and the
// dock, with the bundled fonts and the design's sample sleeves.
//
// Always renders (and fails on layout errors). Writes the PNGs (2× pixels)
// only when asked, so a normal `flutter test` leaves the tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/features/library/presentation/playlist_screenshots_test.dart
//
// Also `B-S63-NewPlaylist` (session 2): Studio's editor with the
// artboard's copy; and the sheets over the scrim and the dock (session 4):
// `A-S63-NewPlaylist` (the name sheet, "Sunday cooking" typed) and `A-` /
// `B-S35-AddToPlaylist` (Liked songs with 212 songs, the artboard's four
// playlists, "Monday, gently" just added). Behind the sheets: this
// playlist (the artboards draw the Library and an album there).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/sleeves/sample_sleeves.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/playlist_summary.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/presentation/shared/add_to_playlist.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_playlist_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_playlist_editor_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_playlist_view.dart';
import 'package:offbeat_music/features/playlists/domain/playlist.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import 'screenshot_support.dart';

/// Where this work item's screenshots go.
const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-035';

/// The artboard's songs (`list` in `playlist`), each with its sample
/// sleeve, artist and length (`gen/data.js`). The kit's sample sleeves
/// have no `sunlight` or `postcards`: `summer` and `lanterns` stand in.
const List<(String, String, String, int)> _songs = [
  ('Salt in the Wiring', 'lowtide', 'Mira Solanke', 3 * 60 + 42),
  ('Tin Roof Rain', 'tinroof', 'Little Ember Choir', 3 * 60 + 20),
  ('Borrowed Sunlight', 'summer', 'Halden Reyes', 4 * 60 + 44),
  ('Chai at Midnight', 'marine', 'Kavya Meridian', 3 * 60 + 12),
  ('Velvet Static', 'velvet', 'Riya Fontaine', 3 * 60 + 55),
  ('Windowseat', 'nightbus', 'Juno Varela', 2 * 60 + 59),
  ('Small Hours', 'smallhours', 'Okonkwo Bell', 4 * 60 + 38),
  ('Loose Change', 'lanterns', 'Cassette Uncle', 3 * 60 + 24),
];

/// Sixteen more songs below the fold, so the details read as drawn ("24
/// songs, 1 hr 32 min": 1794 s above, 16 × 233 s here).
const int _moreSongs = 16;
const int _moreSeconds = 233;

/// Album ids by sample sleeve, so each row finds its sleeve.
final Map<String, MediaId> _albums = {
  for (final (i, (_, sleeve, _, _)) in _songs.indexed)
    sleeve: MediaId.mediaStore(500 + i),
};

Track _track(int i, String title, String sleeve, String artist, int s) => Track(
  id: MediaId.mediaStore(1001 + i),
  uri: 'content://media/external/audio/media/${1001 + i}',
  title: title,
  artist: artist,
  artistId: MediaId.mediaStore(200 + i),
  album: sleeve,
  albumId: _albums[sleeve]!,
  duration: Duration(seconds: s),
  dateAdded: DateTime.utc(2026, 11, 1),
  dateModified: DateTime.utc(2026, 11, 1),
);

final List<Track> _tracks = [
  for (final (i, (title, sleeve, artist, seconds)) in _songs.indexed)
    _track(i, title, sleeve, artist, seconds),
  for (var i = 0; i < _moreSongs; i++)
    _track(
      _songs.length + i,
      'More $i',
      'lowtide',
      'Mira Solanke',
      _moreSeconds,
    ),
];

final PlaylistContent _monday = PlaylistContent(
  subject: AppPlaylistSubject(
    Playlist(
      id: 1,
      name: 'Monday, gently',
      description: 'Made for you',
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 1),
    ),
  ),
  items: [for (final track in _tracks) PlaylistItem(track: track)],
);

final PlaylistActions _actions = PlaylistActions(
  onBack: () {},
  onPlay: () {},
  onShuffle: () {},
  onPlayAt: (_) {},
  onTrackOptions: (_) {},
  onSort: () {},
  onMove: (_, _) {},
  onRemove: (_) {},
  onRetry: () {},
);

ImageProvider? _artworkOf(MediaId albumId, {bool large = false}) {
  for (final MapEntry(:key, :value) in _albums.entries) {
    if (value == albumId) return SampleSleeve(key);
  }
  return null;
}

void main() {
  setUpAll(loadScreenshotFonts);

  for (final (artboard, mode) in const [
    ('A-S21-Playlist', AppMode.simple),
    ('B-S21-Playlist', AppMode.studio),
  ]) {
    testWidgets(artboard, (tester) async {
      final content = AsyncData<PlaylistContent?>(_monday);
      await captureArtboard(
        tester,
        artboard,
        mode,
        mode == AppMode.simple
            ? SimplePlaylistView(
                content: content,
                items: _monday.items,
                chosenCover: const SampleSleeve('mix-monday'),
                artworkOf: _artworkOf,
                actions: _actions,
                canReorder: true,
              )
            : StudioPlaylistView(
                content: content,
                items: _monday.items,
                chosenCover: const SampleSleeve('mix-monday'),
                artworkOf: _artworkOf,
                actions: _actions,
                canReorder: true,
                sort: PlaylistSort.custom,
              ),
        directory: _directory,
        check: () {
          expect(find.text('24 songs, 1 hr 32 min'), findsOneWidget);
          expect(find.text('Made for you'), findsOneWidget);
          if (mode == AppMode.studio) {
            expect(find.text('Custom order'), findsOneWidget);
          }
        },
      );
    });
  }

  // B-S63: the editor with the artboard's copy; the kit has no `mix-radio`
  // sleeve, `mix-rain` stands in.
  testWidgets('B-S63-NewPlaylist', (tester) async {
    final name = TextEditingController(text: 'Sunday cooking');
    final description = TextEditingController(
      text: 'Loud enough to hear over the pan',
    );
    addTearDown(name.dispose);
    addTearDown(description.dispose);
    await captureArtboard(
      tester,
      'B-S63-NewPlaylist',
      AppMode.studio,
      StudioPlaylistEditorView(
        editing: false,
        cover: const PlaylistCover(
          size: StudioPlaylistEditorView.coverSize,
          image: SampleSleeve('mix-rain'),
          sleeves: [],
        ),
        coverIsMosaic: true,
        name: name,
        description: description,
        canSave: true,
        onClose: () {},
        onSave: () {},
        onChangeCover: () {},
      ),
      directory: _directory,
      check: () {
        expect(find.text('Change cover'), findsOneWidget);
        expect(find.text('Made from your songs'), findsOneWidget);
      },
    );
  });

  Widget behind(AppMode mode) => mode == AppMode.simple
      ? SimplePlaylistView(
          content: AsyncData<PlaylistContent?>(_monday),
          items: _monday.items,
          chosenCover: const SampleSleeve('mix-monday'),
          artworkOf: _artworkOf,
          actions: _actions,
          canReorder: true,
        )
      : StudioPlaylistView(
          content: AsyncData<PlaylistContent?>(_monday),
          items: _monday.items,
          chosenCover: const SampleSleeve('mix-monday'),
          artworkOf: _artworkOf,
          actions: _actions,
          canReorder: true,
          sort: PlaylistSort.custom,
        );

  testWidgets('A-S63-NewPlaylist', (tester) async {
    await captureArtboard(
      tester,
      'A-S63-NewPlaylist',
      AppMode.simple,
      behind(AppMode.simple),
      directory: _directory,
      sheet: PlaylistNameSheet(
        title: 'New playlist',
        confirmLabel: 'Create',
        initialName: 'Sunday cooking',
        onConfirm: (_) async {},
      ),
      check: () => expect(find.text('Cancel'), findsOneWidget),
    );
  });

  /// The artboard's playlists (`PLAYLISTS` in `gen/s_shared.js`), most
  /// recently changed first.
  final playlists = [
    for (final (i, (name, count)) in const [
      ('Monday, gently', 24),
      ('Long drive', 58),
      ('Rain on the window', 30),
      ('Late shift', 40),
    ].indexed)
      PlaylistSummary(
        playlist: Playlist(
          id: i + 1,
          name: name,
          createdAt: DateTime.utc(2026, 11, 1),
          updatedAt: DateTime.utc(2026, 11, 30 - i),
        ),
        trackCount: count,
      ),
  ];

  for (final (artboard, mode) in const [
    ('A-S35-AddToPlaylist', AppMode.simple),
    ('B-S35-AddToPlaylist', AppMode.studio),
  ]) {
    testWidgets(artboard, (tester) async {
      await captureArtboard(
        tester,
        artboard,
        mode,
        behind(mode),
        directory: _directory,
        sheet: ProviderScope(
          overrides: [
            libraryPlaylistsProvider(LibrarySort.recent)
                .overrideWith((ref) => Stream.value(playlists)),
            likedSongsProvider.overrideWith(
              (ref) => Stream.value(List.filled(212, _tracks.first)),
            ),
            isLikedProvider.overrideWith((ref, _) => Stream.value(false)),
            addToPlaylistControllerProvider.overrideWith2((_) => _JustAdded()),
          ],
          child: AddToPlaylistSheet(trackId: _tracks.first.id.value),
        ),
        check: () {
          expect(find.text('212 songs'), findsOneWidget);
          expect(find.text('Added'), findsOneWidget);
        },
      );
    });
  }
}

/// The sheet with "Monday, gently" just added, as the artboard shows it.
class _JustAdded extends AddToPlaylistController {
  @override
  AddToPlaylistState build(String songs) => const AddToPlaylistState(
    added: {
      1: [1],
    },
  );
}
