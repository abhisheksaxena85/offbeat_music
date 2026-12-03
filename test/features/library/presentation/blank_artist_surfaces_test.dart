// BUG-010: a song and an album whose artist tag is missing (stored blank,
// WI-022) read "Unknown artist" wherever an artist is shown, in both modes:
// Home, the Library's rows and tiles, Search's rows and top result, the
// Album and Artist pages, the dock / mini-player, Now Playing, the media
// notification (the queue item) and the widgets. No line ends in "by"
// with nothing after it. The app runs on fakes with WI-023's seeded library
// (fictional) plus an album with no artist tag (as "a004" on the emulator).
import 'package:drift/drift.dart' show InsertMode;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/library/data/source/library_rows.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/track.dart';
import 'package:offbeat_music/features/player/data/queue_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/widgets/data/widget_providers.dart';

import '../../player/presentation/now_playing_app.dart';
import '../data/seeded_library.dart';

const _unknown = 'Unknown artist';
final _artistId = MediaId.mediaStore(99);
final _albumId = MediaId.mediaStore(199);

/// Song [n] of "Aaa Tones": no artist tag, so stored blank (WI-022). Added after
/// every seeded album, so Home's "Recently added" shows it first.
Track _blankTrack(int n) => seedTrack(0, n).copyWith(
  id: MediaId.mediaStore(9001 + n),
  uri: 'content://media/external/audio/media/${9001 + n}',
  title: 'Aaa Tone ${n + 1}',
  artist: '',
  artistId: _artistId,
  album: 'Aaa Tones',
  albumId: _albumId,
  folderPath: 'external_primary/Music/a004',
  fileName: 'tone${n + 1}.mp3',
  dateAdded: DateTime.utc(2026, 11, 30),
  dateModified: DateTime.utc(2026, 11, 30),
);

final List<Track> _blankTracks = [_blankTrack(0), _blankTrack(1)];

/// Adds "Aaa Tones" (two songs, no artist) to the running app's library, as a
/// scan would.
Future<void> _addBlankAlbum(NowPlayingApp s) async {
  final db = s.app.database;
  final rows = [for (final track in _blankTracks) trackRowFor(track)];
  final collections = LibraryCollections.of(rows);
  await s.tester.runAsync(
    () => db.batch((batch) {
      batch.insertAll(db.tracks, rows);
      batch.insertAll(db.albums, collections.albums.values);
      batch.insertAll(db.artists, collections.artists.values);
      batch.insertAll(
        db.folders,
        collections.folders.values,
        mode: InsertMode.insertOrIgnore,
      );
    }),
  );
  await s.settleAll();
}

/// AC2: no text on the screen, and no screen-reader label, ends in "by"
/// with nothing after it, and none is "Album by" / "Song by".
void _expectNoCutArtist(WidgetTester tester, String where) {
  final cut = RegExp(r'\bby\s*$');
  final texts = [
    for (final text in tester.widgetList<Text>(find.byType(Text)))
      text.data ?? text.textSpan?.toPlainText() ?? '',
  ];
  expect(
    texts.where(cut.hasMatch),
    isEmpty,
    reason: '$where: a line ends in "by"',
  );
  expect(find.bySemanticsLabel(cut), findsNothing, reason: where);
}

void main() {
  for (final mode in AppMode.values) {
    group(mode.name, () {
      testWidgets('a blank artist reads "Unknown artist" on every surface', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        final s = await NowPlayingApp.launch(tester, mode, queue: const []);
        await _addBlankAlbum(s);

        // Home: "Recently added" (Simple) / "New for you" (Studio).
        s.router.go(AppRoutes.home(mode));
        await s.settleAll();
        expect(find.text('Aaa Tones'), findsWidgets);
        expect(find.text(_unknown), findsWidgets, reason: 'Home');
        _expectNoCutArtist(tester, 'Home');

        // Library: Albums, Artists, Songs.
        s.router.go(AppRoutes.tab(mode, ShellTab.library));
        await s.settleAll();
        await tester.tap(find.text('Albums'));
        await s.settleAll();
        expect(
          find.text('Album by $_unknown'),
          findsWidgets,
          reason: 'Library albums',
        );
        _expectNoCutArtist(tester, 'Library albums');
        await tester.tap(find.text('Artists'));
        await s.settleAll();
        expect(find.text(_unknown), findsWidgets, reason: 'Library artists');
        _expectNoCutArtist(tester, 'Library artists');
        await tester.tap(find.text('Songs'));
        await s.settleAll();
        await tester.scrollUntilVisible(
          find.text('Aaa Tone 1'),
          500,
          maxScrolls: 100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text(_unknown), findsWidgets, reason: 'Library songs');
        _expectNoCutArtist(tester, 'Library songs');

        // Search: "Aaa Tone" puts the album on top ("Album by") over both
        // songs' rows; "Aaa Tone 1" puts the song on top ("Song by").
        final search = AppRoutes.tab(mode, ShellTab.search);
        s.router.go(ShellScreens.searchResultsUnder(search, query: 'Aaa Tone'));
        await s.settleAll();
        await s.settleAll();
        expect(
          find.text('Album by $_unknown'),
          findsOneWidget,
          reason: 'Search top result (album)',
        );
        expect(find.text('Aaa Tone 2'), findsOneWidget);
        expect(
          find.text(_unknown),
          findsNWidgets(2),
          reason: 'Search song rows',
        );
        _expectNoCutArtist(tester, 'Search album');
        await tester.enterText(find.byType(EditableText).first, 'Aaa Tone 1');
        await s.settleAll();
        await s.settleAll();
        expect(
          find.text('Song by $_unknown'),
          findsOneWidget,
          reason: 'Search top result (song)',
        );
        _expectNoCutArtist(tester, 'Search song');

        // The Album and Artist pages.
        final home = AppRoutes.home(mode);
        s.router.go(
          ShellScreens.album.locationUnder(home, {'albumId': _albumId.value}),
        );
        await s.settleAll();
        expect(find.text(_unknown), findsWidgets, reason: 'Album');
        _expectNoCutArtist(tester, 'Album');
        s.router.go(
          ShellScreens.artist.locationUnder(home, {
            'artistId': _artistId.value,
          }),
        );
        await s.settleAll();
        expect(find.text(_unknown), findsWidgets, reason: 'Artist');
        _expectNoCutArtist(tester, 'Artist');

        // Playing: the notification's item, the widgets, the dock and Now
        // Playing.
        s.router.go(home);
        await s.settleAll();
        // Queued (paused) as screens queue songs: the items come from
        // QueueControls (OffbeatMediaItems.fromTrack).
        final controls = s.container.read(queueControlsProvider);
        final items = await tester.runAsync(
          () => controls.itemsFor(_blankTracks),
        );
        await s.app.handler.setQueue(items!);
        await s.settleAll();
        final item = s.app.handler.mediaItem.value!;
        expect(item.title, 'Aaa Tone 1');
        expect(item.artist, _unknown, reason: 'media notification');
        final widgets = s.container.read(homeWidgetSnapshotProvider);
        expect(widgets.track!.artist, _unknown, reason: 'widgets');
        if (mode == AppMode.studio) {
          // Only Studio's widget lists the songs up next.
          expect(widgets.upNext.first.artist, _unknown, reason: 'widgets');
        }
        if (mode == AppMode.studio) {
          expect(find.text(_unknown), findsWidgets, reason: 'mini-player');
        } else {
          expect(
            find.bySemanticsLabel(RegExp('Aaa Tone 1 by $_unknown')),
            findsOneWidget,
            reason: 'dock',
          );
        }
        _expectNoCutArtist(tester, 'dock');
        await s.open();
        expect(find.text(_unknown), findsWidgets, reason: 'Now Playing');
        _expectNoCutArtist(tester, 'Now Playing');

        // Stored data stays the tag's (WI-022).
        final stored = await tester.runAsync(
          () => s.app.database
              .customSelect(
                "SELECT artist FROM tracks WHERE album = 'Aaa Tones'",
              )
              .get(),
        );
        expect(
          [for (final row in stored!) row.read<String>('artist')],
          ['', ''],
        );
        semantics.dispose();
      });
    });
  }
}
