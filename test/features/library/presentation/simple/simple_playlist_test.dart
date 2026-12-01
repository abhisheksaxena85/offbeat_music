// WI-035 session 1: Simple's Playlist (S-21, `A-S21-Playlist`) in the app,
// on the seeded library ("Monday, gently", playlist 1: the first four
// songs of album 0 "Low Tide Radio", 151–154 s; "Liked songs": four liked
// songs in the library, a fifth like whose song is gone): the artboard's
// copy, Play / Shuffle / a row with the playlist (or Liked songs) as the
// queue's source (WI-055), reorder by drag, remove with undo, Liked songs
// (unlike with undo, no reorder), a gone playlist, and the layout at two
// phone sizes and two text sizes.
import 'package:audio_service/audio_service.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/simple/simple_dock.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_playlist_view.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

/// "Monday, gently" (the first seeded playlist).
const int _monday = 1;

/// The Playlist [playlistId] below the Library tab.
Future<LibraryApp> _open(
  WidgetTester tester, {
  String playlistId = '$_monday',
}) async {
  final s = await LibraryApp.launch(tester, AppMode.simple);
  s.router.go(
    ShellScreens.playlist.locationUnder(s.library, {'playlistId': playlistId}),
  );
  await s.settleData();
  expect(find.byType(SimplePlaylistView), findsOneWidget);
  return s;
}

/// Song n of album 0.
String _title(int n) => seedTrack(0, n).title;

Finder _row(String title) => find.widgetWithText(OffbeatTrackRow, title);

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

/// The titles of the rows, top to bottom.
List<String> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<OffbeatTrackRow>(
    find.byType(OffbeatTrackRow),
  ))
    row.title,
];

/// The stored songs of [playlistId], in order.
Future<List<String>> _stored(LibraryApp s, int playlistId) async =>
    (await s.tester.runAsync(
      () => DriftPlaylistRepository(s.db).entries(playlistId),
    ))!.map((e) => e.trackId.value).toList();

Future<void> _swipeAway(WidgetTester tester, Finder row) async {
  await tester.drag(row, const Offset(-600, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("the artboard's parts with the playlist's data: cover, "
      'title, songs and length, Play, Shuffle, 60 px rows with sleeve, '
      'artist and more', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    expect(find.bySemanticsLabel('Playlist cover: Monday, gently'), findsOne);
    final cover = tester.widget<PlaylistCover>(find.byType(PlaylistCover));
    expect(cover.size, 140);
    // One album among its songs: its sleeve alone, no mosaic.
    expect(cover.sleeves, hasLength(1));
    expect(find.text('Monday, gently'), findsOneWidget);
    // 151 … 154 s = 10 min 10 s.
    expect(find.text('4 songs, 10 min'), findsOneWidget);
    expect(_pill('Play'), findsOneWidget);
    expect(_pill('Shuffle'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOne);
    // ADR-008 / later sessions: no download, no Add songs, no options yet.
    expect(find.bySemanticsLabel('Download playlist'), findsNothing);
    expect(find.text('Custom order'), findsNothing, reason: 'Studio only');

    expect(_rows(tester), [for (var n = 0; n < 4; n++) _title(n)]);
    final first = tester.widget<OffbeatTrackRow>(_row(_title(0)));
    expect(first.lead, OffbeatTrackLead.artwork);
    expect(first.subtitle, 'Mira Solanke');
    expect(first.trailing, OffbeatTrackTrailing.more);
    expect(tester.getSize(_row(_title(0))).height, 60);
    expect(
      find.bySemanticsLabel('More options for ${_title(0)}'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('Play: the playlist from its first song, in order, as the '
      'playlist (WI-055)', (tester) async {
    final s = await _open(tester);
    await s.app.handler.setShuffleMode(AudioServiceShuffleMode.all);

    await tester.tap(_pill('Play'));
    await s.settlePlayback();

    final handler = s.app.handler;
    expect(handler.queueSource, const PlaylistPlaySource(_monday));
    expect(
      [for (final item in handler.queue.value) item.id],
      [for (var n = 0; n < 4; n++) seedTrackId(0, n).value],
    );
    expect(handler.playbackState.value.queueIndex, 0);
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.none,
    );
    await tester.pump();
    expect(tester.widget<OffbeatTrackRow>(_row(_title(0))).current, isTrue);
    await s.stopPlayback();
  });

  testWidgets('Shuffle: shuffled from a random song; a row: from that song; '
      'both as the playlist', (tester) async {
    final s = await _open(tester);
    final handler = s.app.handler;

    await tester.tap(_pill('Shuffle'));
    await s.settlePlayback();
    expect(handler.queueSource, const PlaylistPlaySource(_monday));
    expect(handler.queue.value, hasLength(4));
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.all,
    );
    await s.stopPlayback();
    await handler.setShuffleMode(AudioServiceShuffleMode.none);

    await tester.tap(find.text(_title(2)));
    await s.settlePlayback();
    expect(handler.queueSource, const PlaylistPlaySource(_monday));
    expect(handler.playbackState.value.queueIndex, 2);
    expect(handler.mediaItem.value?.title, _title(2));
    await s.stopPlayback();
  });

  testWidgets('reorder: a long press picks a row up and a drag drops it at '
      'its new place, stored', (tester) async {
    final s = await _open(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text(_title(0))),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    // Two 60 px rows down: after song 2.
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(_rows(tester), [_title(1), _title(2), _title(0), _title(3)]);
    await s.settleData();
    expect(await _stored(s, _monday), [
      seedTrackId(0, 1).value,
      seedTrackId(0, 2).value,
      seedTrackId(0, 0).value,
      seedTrackId(0, 3).value,
    ]);
    expect(_rows(tester), [_title(1), _title(2), _title(0), _title(3)]);
  });

  testWidgets('reorder for screen readers: Move up / Move down', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final s = await _open(tester);

    // The row's node: the first one up from its title with actions.
    var node = tester.getSemantics(find.text(_title(1)));
    while ((node.getSemanticsData().customSemanticsActionIds ?? []).isEmpty) {
      node = node.parent!;
    }
    final actions = node.getSemanticsData().customSemanticsActionIds!;
    final labels = [
      for (final id in actions) CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(
      labels,
      containsAll(['Move up', 'Move down', 'Remove from playlist']),
    );
    final up = actions.firstWhere(
      (id) => CustomSemanticsAction.getAction(id)!.label == 'Move up',
    );
    node.owner!.performAction(node.id, SemanticsAction.customAction, up);
    await tester.pumpAndSettle();
    await s.settleData();
    expect(_rows(tester), [_title(1), _title(0), _title(2), _title(3)]);
    expect((await _stored(s, _monday)).take(2), [
      seedTrackId(0, 1).value,
      seedTrackId(0, 0).value,
    ]);
    semantics.dispose();
  });

  testWidgets('remove: a row swiped away leaves the playlist; Undo puts it '
      'back at its place', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _open(tester);

    await _swipeAway(tester, _row(_title(1)));
    expect(_rows(tester), [_title(0), _title(2), _title(3)]);
    await s.settleData();
    expect(await _stored(s, _monday), hasLength(3));
    expect(find.text('Removed from Monday, gently'), findsOneWidget);
    expect(find.text('3 songs, 8 min'), findsOneWidget);
    // On a Material, so the text has no "missing Material" underline.
    final style = DefaultTextStyle.of(
      tester.element(find.text('Removed from Monday, gently')),
    ).style;
    expect(style.decoration, isNot(TextDecoration.underline));

    // Above the dock, inside the screen margins.
    final bar = tester.getRect(find.byType(PlaylistUndoBar));
    expect(bar.left, 20);
    expect(bar.right, 390 - 20);
    expect(bar.bottom, lessThan(tester.getRect(find.byType(SimpleDock)).top));

    await tester.tap(find.text('Undo'));
    await s.settleData();
    expect(find.byType(PlaylistUndoBar), findsNothing);
    expect(_rows(tester), [for (var n = 0; n < 4; n++) _title(n)]);
    expect(await _stored(s, _monday), [
      for (var n = 0; n < 4; n++) seedTrackId(0, n).value,
    ]);
  });

  testWidgets('the undo bar goes after ${PlaylistPage.undoTime.inSeconds} s; '
      'the song stays out', (tester) async {
    final s = await _open(tester);

    await _swipeAway(tester, _row(_title(0)));
    await s.settleData();
    expect(find.byType(PlaylistUndoBar), findsOneWidget);
    await tester.pump(PlaylistPage.undoTime);
    await tester.pumpAndSettle();
    expect(find.byType(PlaylistUndoBar), findsNothing);
    expect(await _stored(s, _monday), hasLength(3));
  });

  testWidgets('Liked songs: newest like first, as Liked songs (WI-055); a '
      'song swiped away is unliked, Undo likes it again at its place; no '
      'reorder', (tester) async {
    final s = await _open(tester, playlistId: ShellScreens.likedSongsId);

    final liked = [
      seedTrack(23, 9),
      seedTrack(9, 1),
      seedTrack(4, 4),
      seedTrack(0, 0),
    ];
    final seconds = liked.fold(0, (sum, t) => sum + t.duration.inSeconds);
    expect(find.text('Liked songs'), findsOneWidget);
    expect(find.text('4 songs, ${(seconds / 60).round()} min'), findsOne);
    expect(_rows(tester), [for (final t in liked) t.title]);
    expect(find.byType(ReorderableDelayedDragStartListener), findsNothing);

    await tester.tap(_pill('Play'));
    await s.settlePlayback();
    expect(s.app.handler.queueSource, PlaySource.liked);
    await s.stopPlayback();

    await _swipeAway(tester, _row(liked[1].title));
    await s.settleData();
    expect(find.text('Removed from Liked songs'), findsOneWidget);
    final likes = DriftLikeRepository(s.db);
    expect(await tester.runAsync(() => likes.forTrack(liked[1].id)), isNull);

    await tester.tap(find.text('Undo'));
    await s.settleData();
    expect(_rows(tester), [for (final t in liked) t.title]);
    expect(
      (await tester.runAsync(() => likes.forTrack(liked[1].id)))?.likedAt,
      seedPlaysStart.add(const Duration(hours: 2)),
    );
  });

  testWidgets('More options → Delete playlist: back to the Library, the '
      'playlist gone, "Deleted …" with Undo above the dock; Undo brings it '
      'back with its id and songs', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _open(tester);
    final before = await _stored(s, _monday);

    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    await tester.tap(find.text('Delete playlist'));
    await s.settleData();
    await tester.pumpAndSettle();

    expect(s.location(), s.library);
    expect(find.text('Deleted Monday, gently'), findsOneWidget);
    expect(
      await tester.runAsync(() => DriftPlaylistRepository(s.db).byId(_monday)),
      isNull,
    );
    final bar = tester.getRect(find.byType(PlaylistUndoBar));
    expect(bar.bottom, lessThan(tester.getRect(find.byType(SimpleDock)).top));

    await tester.tap(find.text('Undo'));
    await s.settleData();
    expect(find.byType(PlaylistUndoBar), findsNothing);
    final back = await tester.runAsync(
      () => DriftPlaylistRepository(s.db).byId(_monday),
    );
    expect(back?.name, 'Monday, gently');
    expect(await _stored(s, _monday), before);
  });

  testWidgets('a delete without Undo stays deleted once the bar goes', (
    tester,
  ) async {
    final s = await _open(tester);
    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete playlist'));
    await s.settleData();
    await tester.pump(PlaylistPage.undoTime);
    await tester.pumpAndSettle();
    expect(find.byType(PlaylistUndoBar), findsNothing);
    expect(
      await tester.runAsync(() => DriftPlaylistRepository(s.db).byId(_monday)),
      isNull,
    );
    expect(await _stored(s, _monday), isEmpty);
  });

  testWidgets('a playlist that is not there (deleted, or an id that names '
      'nothing): the gone block', (tester) async {
    await _open(tester, playlistId: '999');
    expect(find.text("This playlist isn't here any more"), findsOneWidget);
    expect(find.text('It was deleted.'), findsOneWidget);
    expect(find.byType(OffbeatTrackRow), findsNothing);
  });

  testWidgets('an empty playlist: "No songs yet", Play and Shuffle off', (
    tester,
  ) async {
    // "rain on the window" (3) has no songs.
    await _open(tester, playlistId: '3');
    expect(find.text('No songs yet'), findsOneWidget);
    expect(find.text('0 songs, 0 min'), findsOneWidget);
    expect(tester.widget<OffbeatPillButton>(_pill('Play')).onPressed, isNull);
    expect(
      tester.widget<OffbeatPillButton>(_pill('Shuffle')).onPressed,
      isNull,
    );
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('layout ${size.width.toInt()} × ${size.height.toInt()}, '
          'text × $scale: no overflow', (tester) async {
        setScreen(tester, size, scale);
        await _open(tester);
        expect(tester.takeException(), isNull);
        final scroll = find.descendant(
          of: find.byType(SimplePlaylistView),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        );
        await tester.scrollUntilVisible(
          find.text(_title(3)),
          200,
          scrollable: scroll,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
