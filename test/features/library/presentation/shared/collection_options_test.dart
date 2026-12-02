// WI-039 session 1 (carried over from WI-034 / WI-038, owner decision
// 2026-12-01, option A for the button only): the "More options" button of
// Album and Artist (`A-S20`, `B-S20`, `A-S22`, `B-S22`) opens the album's or
// artist's options: Play next, Add to queue, Add to playlist (all its
// songs), Pin / Unpin (Studio artist: Follow / Unfollow), Go to artist
// (album only). No album heart (likes are per song). On the seeded
// library: album 5 (10 songs, by artist 2), artist 2 (albums 3–5, 30 songs).
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/presentation/shared/add_to_playlist.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/artist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/collection_options.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

const int _album = 5;
const int _artist = 2;

String _albumAt(String base) => Uri.decodeComponent(
  ShellScreens.album.locationUnder(base, {
    'albumId': seedAlbumId(_album).value,
  }),
);

String _artistAt(String base) => Uri.decodeComponent(
  ShellScreens.artist.locationUnder(base, {
    'artistId': seedArtistId(_artist).value,
  }),
);

/// Album 5's songs in album order (track numbers 1–10).
List<String> get _albumSongs => [
  for (var n = 0; n < 10; n++) seedTrackId(_album, n).value,
];

Finder _item(String label) => find.widgetWithText(LibrarySheetItem, label);

Finder get _moreOptions => find.bySemanticsLabel('More options');

List<String> _items(WidgetTester tester) => [
  for (final item in tester.widgetList<LibrarySheetItem>(
    find.byType(LibrarySheetItem),
  ))
    item.label,
];

/// Opens [location] and its "More options".
Future<LibraryApp> _openOptions(
  WidgetTester tester,
  AppMode mode,
  String Function(LibraryApp s) location,
) async {
  final s = await LibraryApp.launch(tester, mode);
  s.router.go(location(s));
  await s.settleData();
  expect(_moreOptions, findsOneWidget);
  await tester.tap(_moreOptions);
  await s.settleData();
  expect(find.byType(CollectionOptionsSheet), findsOneWidget);
  return s;
}

List<String> _queue(LibraryApp s) => [
  for (final item in s.app.handler.queue.value) item.id,
];

void main() {
  for (final mode in AppMode.values) {
    testWidgets('${mode.name} Album: "More options" in the top bar opens the '
        "album's options: the album, Play next, Add to queue, Add to "
        'playlist, Pin, Go to artist; no heart, no Like', (tester) async {
      await _openOptions(tester, mode, (s) => _albumAt(s.library));

      final sheet = find.byType(CollectionOptionsSheet);
      expect(
        find.descendant(of: sheet, matching: find.text(seedAlbums[_album])),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Album by ${seedArtists[_artist - 1]}'),
        ),
        findsOneWidget,
      );
      expect(_items(tester), [
        'Play next',
        'Add to queue',
        'Add to playlist',
        'Pin',
        'Go to artist',
      ]);
      expect(find.text('Like'), findsNothing);
      expect(find.bySemanticsLabel('Close'), findsOneWidget);
    });
  }

  testWidgets('the button sits at the right end of the top bar, 48 px, '
      'drawn in text-1 with the ellipsis', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.simple);
    s.router.go(_albumAt(s.library));
    await s.settleData();
    final button = find.ancestor(
      of: find.byIcon(OffbeatIcons.ellipsis),
      matching: find.bySemanticsLabel('More options'),
    );
    expect(button, findsOneWidget);
    final box = tester.getRect(_moreOptions);
    expect(box.size, const Size(48, 48));
    final back = tester.getRect(find.bySemanticsLabel('Back'));
    expect(box.top, back.top);
    expect(
      tester.view.physicalSize.width / tester.view.devicePixelRatio - box.right,
      6,
    );
  });

  testWidgets('Play next and Add to queue put every song of the album in '
      'the queue, in album order, and close the sheet', (tester) async {
    final s = await _openOptions(
      tester,
      AppMode.simple,
      (s) => _albumAt(s.library),
    );

    await tester.tap(_item('Add to queue'));
    await s.settleData();
    await s.settlePlayback();
    expect(find.byType(CollectionOptionsSheet), findsNothing);
    expect(s.location(), _albumAt(s.library));
    expect(_queue(s), _albumSongs);

    await tester.tap(_moreOptions);
    await s.settleData();
    await tester.tap(_item('Play next'));
    await s.settleData();
    await s.settlePlayback();
    // After the current song (the album's first), the album again.
    expect(_queue(s), [
      _albumSongs.first,
      ..._albumSongs,
      ..._albumSongs.skip(1),
    ]);
    await s.stopPlayback();
  });

  testWidgets('Pin pins the album to the Library; the sheet then offers '
      'Unpin, which unpins it', (tester) async {
    final s = await _openOptions(
      tester,
      AppMode.studio,
      (s) => _albumAt(s.library),
    );

    await tester.tap(_item('Pin'));
    await s.settleData();
    expect(find.byType(CollectionOptionsSheet), findsNothing);
    expect(await s.storedPins(), contains(AlbumPin(seedAlbumId(_album))));

    await tester.tap(_moreOptions);
    await s.settleData();
    await tester.tap(_item('Unpin'));
    await s.settleData();
    expect(
      await s.storedPins(),
      isNot(contains(AlbumPin(seedAlbumId(_album)))),
    );
  });

  testWidgets('Go to artist closes the sheet and opens the album\'s artist '
      'below the same tab', (tester) async {
    final s = await _openOptions(
      tester,
      AppMode.simple,
      (s) => _albumAt(s.library),
    );

    await tester.tap(_item('Go to artist'));
    await s.settleData();
    expect(find.byType(CollectionOptionsSheet), findsNothing);
    expect(s.location(), _artistAt(s.library));
    expect(find.byType(ArtistPage), findsOneWidget);
    // Back returns to the album.
    s.router.pop();
    await s.settleData();
    expect(find.byType(AlbumPage), findsOneWidget);
  });

  testWidgets('Add to playlist opens the sheet above the options with every '
      'song; no Liked songs row; a tap adds all ten, a second takes them '
      'back', (tester) async {
    final s = await _openOptions(
      tester,
      AppMode.simple,
      (s) => _albumAt(s.library),
    );

    await tester.tap(_item('Add to playlist'));
    await s.settleData();
    expect(find.byType(AddToPlaylistSheet), findsOneWidget);
    expect(find.byType(CollectionOptionsSheet), findsOneWidget);
    expect(find.text('Liked songs'), findsNothing);

    Future<List<String>> entries() async => (await tester.runAsync(() async {
      final playlist = await (s.db.select(
        s.db.playlists,
      )..where((p) => p.name.equals('Long drive'))).getSingle();
      final rows =
          await (s.db.select(s.db.playlistEntries)
                ..where((e) => e.playlistId.equals(playlist.id))
                ..orderBy([(e) => OrderingTerm(expression: e.position)]))
              .get();
      return [for (final row in rows) row.trackId];
    }))!;

    final before = await entries();
    expect(before, hasLength(2));
    await tester.tap(find.text('Long drive'));
    await s.settleData();
    expect(await entries(), [...before, ..._albumSongs]);
    expect(find.text('Added'), findsOneWidget);

    await tester.tap(find.text('Long drive'));
    await s.settleData();
    expect(await entries(), before);
  });

  testWidgets('Simple Artist: Play next, Add to queue, Add to playlist, Pin '
      '(no Go to artist); Pin pins the artist', (tester) async {
    final s = await _openOptions(
      tester,
      AppMode.simple,
      (s) => _artistAt(s.library),
    );

    expect(
      find.descendant(
        of: find.byType(CollectionOptionsSheet),
        matching: find.text(seedArtists[_artist - 1]),
      ),
      findsOneWidget,
    );
    expect(find.text('Artist, 30 songs'), findsOneWidget);
    expect(_items(tester), [
      'Play next',
      'Add to queue',
      'Add to playlist',
      'Pin',
    ]);
    await tester.tap(_item('Pin'));
    await s.settleData();
    expect(await s.storedPins(), contains(ArtistPin(seedArtistId(_artist))));
  });

  testWidgets('Studio Artist: Follow / Unfollow, the same as the page\'s '
      'Follow button; Add to queue queues all 30 songs', (tester) async {
    final s = await _openOptions(
      tester,
      AppMode.studio,
      (s) => _artistAt(s.library),
    );

    expect(_items(tester), [
      'Play next',
      'Add to queue',
      'Add to playlist',
      'Follow',
    ]);
    await tester.tap(_item('Follow'));
    await s.settleData();
    expect(await s.storedPins(), contains(ArtistPin(seedArtistId(_artist))));
    // The page's button follows the pin.
    expect(find.text('Following'), findsOneWidget);

    await tester.tap(_moreOptions);
    await s.settleData();
    await tester.tap(_item('Unfollow'));
    await s.settleData();
    expect(
      await s.storedPins(),
      isNot(contains(ArtistPin(seedArtistId(_artist)))),
    );

    await tester.tap(_moreOptions);
    await s.settleData();
    await tester.tap(_item('Add to queue'));
    await s.settleData();
    await s.settlePlayback();
    expect(_queue(s), hasLength(30));
    await s.stopPlayback();
  });

  testWidgets('Close closes the sheet and stays on the page', (tester) async {
    final s = await _openOptions(
      tester,
      AppMode.simple,
      (s) => _albumAt(s.library),
    );
    await tester.tap(find.bySemanticsLabel('Close'));
    await s.settleData();
    expect(find.byType(CollectionOptionsSheet), findsNothing);
    expect(s.location(), _albumAt(s.library));
  });

  testWidgets('a gone album has no "More options"', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.simple);
    s.router.go(
      Uri.decodeComponent(
        ShellScreens.album.locationUnder(s.library, {'albumId': 'ms:999999'}),
      ),
    );
    await s.settleData();
    expect(_moreOptions, findsNothing);
  });

  for (final mode in AppMode.values) {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets('${mode.name} album and artist options lay out at $size, '
            'text ×$scale', (tester) async {
          setScreen(tester, size, scale);
          final s = await _openOptions(
            tester,
            mode,
            (s) => _albumAt(s.library),
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(_item('Go to artist'));
          await tester.pumpAndSettle();
          expect(_item('Go to artist').hitTestable(), findsOneWidget);
          await tester.tap(find.bySemanticsLabel('Close'));
          await s.settleData();

          s.router.go(_artistAt(s.library));
          await s.settleData();
          await tester.tap(_moreOptions);
          await s.settleData();
          final last = mode == AppMode.studio ? 'Follow' : 'Pin';
          await tester.ensureVisible(_item(last));
          await tester.pumpAndSettle();
          expect(_item(last).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
