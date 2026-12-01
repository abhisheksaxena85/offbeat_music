// WI-035 session 3: Add to playlist (S-35, `A-S35-AddToPlaylist` /
// `B-S35`, alike), opened from a song as `…/track/<id>/add-to-playlist` on
// the seeded library (song 5/0, in no playlist and not liked): the sheet's
// parts, one tap adds the song (the row says "Added", ticked in text-1,
// the order stays), a second tap takes it back, Liked songs likes and
// unlikes, "Find a playlist", "New playlist" makes a playlist with the
// song, Done closes; in both modes; at two phone sizes and two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/library/presentation/shared/add_to_playlist.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

final _track = seedTrackId(5, 0);

/// The sheet for song 5/0 below the Library tab.
Future<LibraryApp> _open(
  WidgetTester tester, {
  AppMode mode = AppMode.simple,
}) async {
  final s = await LibraryApp.launch(tester, mode);
  s.router.go(
    ShellScreens.addToPlaylist.locationUnder(
      ShellScreens.trackOptions.locationUnder(s.library, {
        'trackId': _track.value,
      }),
    ),
  );
  await s.settleData();
  expect(find.byType(AddToPlaylistSheet), findsOneWidget);
  return s;
}

Finder _row(String title) => find.widgetWithText(AddToPlaylistRow, title);

List<String> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<AddToPlaylistRow>(
    find.byType(AddToPlaylistRow),
  ))
    row.title,
];

/// The stored songs of [playlistId].
Future<List<String>> _stored(LibraryApp s, int playlistId) async =>
    (await s.tester.runAsync(
      () => DriftPlaylistRepository(s.db).entries(playlistId),
    ))!.map((e) => e.trackId.value).toList();

void main() {
  testWidgets("the sheet's parts: title, Done, Find a playlist, New "
      'playlist, Liked songs, then the playlists most recently changed '
      'first (no smart playlist)', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _open(tester);

    // Its title (Track options, under it since WI-038, has a tile of the
    // same name).
    expect(
      find.descendant(
        of: find.byType(AddToPlaylistSheet),
        matching: find.text('Add to playlist'),
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(OffbeatPillButton, 'Done'), findsOneWidget);
    expect(find.text('Find a playlist'), findsOneWidget);
    expect(find.text('New playlist'), findsOneWidget);
    // Monday (changed day 5), rain (day 3), Long drive (day 2); Late shift
    // is smart.
    expect(_rows(tester), [
      'Liked songs',
      'Monday, gently',
      'rain on the window',
      'Long drive',
    ]);
    expect(
      tester.widget<AddToPlaylistRow>(_row('Liked songs')).subtitle,
      '4 songs',
    );
    expect(
      tester.widget<AddToPlaylistRow>(_row('Monday, gently')).subtitle,
      '4 songs',
    );
    expect(tester.getSize(_row('Monday, gently')).height, 60);
    expect(
      tester.widget<AddToPlaylistRow>(_row('Monday, gently')).added,
      isFalse,
    );
  });

  testWidgets('one tap adds the song: "Added" and a tick in text-1, the '
      'order stays; a second tap takes it back', (tester) async {
    final s = await _open(tester);

    await tester.tap(_row('Monday, gently'));
    await s.settleData();
    expect(await _stored(s, 1), hasLength(5));
    expect((await _stored(s, 1)).last, _track.value);
    final row = tester.widget<AddToPlaylistRow>(_row('Monday, gently'));
    expect(row.added, isTrue);
    expect(row.subtitle, 'Added');
    final tick = tester.widget<OffbeatIcon>(
      find.descendant(
        of: _row('Monday, gently'),
        matching: find.byWidgetPredicate(
          (w) => w is OffbeatIcon && w.icon == OffbeatIcons.circleCheck,
        ),
      ),
    );
    final c = Theme.of(tester.element(_row('Monday, gently')))
        .extension<OffbeatColors>()!;
    expect(tick.color, c.text1, reason: 'no accent here (§2.2)');
    // The list keeps its order although the playlist just changed.
    expect(_rows(tester)[1], 'Monday, gently');

    await tester.tap(_row('Monday, gently'));
    await s.settleData();
    expect(await _stored(s, 1), hasLength(4));
    expect(
      tester.widget<AddToPlaylistRow>(_row('Monday, gently')).added,
      isFalse,
    );
  });

  testWidgets('Liked songs likes the song, a second tap unlikes it', (
    tester,
  ) async {
    final s = await _open(tester);
    final likes = DriftLikeRepository(s.db);

    await tester.tap(_row('Liked songs'));
    await s.settleData();
    expect(await tester.runAsync(() => likes.forTrack(_track)), isNotNull);
    expect(tester.widget<AddToPlaylistRow>(_row('Liked songs')).added, isTrue);

    await tester.tap(_row('Liked songs'));
    await s.settleData();
    expect(await tester.runAsync(() => likes.forTrack(_track)), isNull);
  });

  testWidgets('Find a playlist: each word starts a word of the name; none '
      'found says so', (tester) async {
    final s = await _open(tester);

    await tester.enterText(find.byType(EditableText), 'LONG');
    await s.settleData();
    expect(_rows(tester), ['Long drive']);

    await tester.enterText(find.byType(EditableText), 'sunday');
    await s.settleData();
    expect(_rows(tester), isEmpty);
    expect(find.text('No playlist called "sunday"'), findsOneWidget);
  });

  testWidgets('New playlist: the name sheet; Create makes a playlist with '
      'the song, shown as added', (tester) async {
    final s = await _open(tester);

    await tester.tap(find.text('New playlist'));
    await tester.pumpAndSettle();
    expect(find.byType(PlaylistNameSheet), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(PlaylistNameSheet),
        matching: find.byType(EditableText),
      ),
      'Sunday cooking',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(OffbeatPillButton, 'Create'));
    await s.settleData();

    expect(find.byType(PlaylistNameSheet), findsNothing);
    final made = (await tester.runAsync(
      () => DriftPlaylistRepository(s.db).all(),
    ))!.where((p) => p.name == 'Sunday cooking').single;
    expect(await _stored(s, made.id), [_track.value]);
    final row = tester.widget<AddToPlaylistRow>(_row('Sunday cooking'));
    expect(row.added, isTrue);
    expect(row.subtitle, 'Added');
  });

  testWidgets('Done closes the sheet', (tester) async {
    final s = await _open(tester);
    await tester.tap(find.widgetWithText(OffbeatPillButton, 'Done'));
    await s.settleData();
    expect(find.byType(AddToPlaylistSheet), findsNothing);
    expect(s.location(), endsWith('/track/${_track.value}'));
  });

  testWidgets('Studio: the same sheet; a tap adds the song', (tester) async {
    final s = await _open(tester, mode: AppMode.studio);
    expect(_rows(tester).first, 'Liked songs');
    await tester.tap(_row('Long drive'));
    await s.settleData();
    expect((await _stored(s, 2)).last, _track.value);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('layout ${size.width.toInt()} × ${size.height.toInt()}, '
          'text × $scale: no overflow', (tester) async {
        setScreen(tester, size, scale);
        await _open(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
