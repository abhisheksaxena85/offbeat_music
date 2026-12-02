// WI-046 session 3: Select mode (S-75, `B-S75-SelectMode`) in the app, on
// the seeded library (240 fictional songs; "Monday, gently" holds the first
// 4, "Late shift" is smart): the ways in (a Studio Library song's
// long-press and its screen-reader action, the Songs list's Select, a
// playlist's Select), checkboxes, the count and length, Select all / none,
// the bulk bar (Add to playlist, Play next, Add to queue, Like / Unlike),
// a playlist's "Add songs" in both modes, what Simple does not have, and
// the layout at two phone sizes and two text sizes. WI-047 (owner decision
// 2026-12-02): Remove on a playlist and Liked songs, with Undo; none on a
// smart playlist or the Library's Songs.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/controls/control_colors.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/presentation/shared/add_to_playlist.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/select_mode_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/select_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_select_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_select_view.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/drift_smart_playlist_rule_repository.dart';
import 'package:offbeat_music/features/playlists/domain/smart_playlist_rule.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

/// The rows of Select mode.
Finder _rows() => find.byType(SelectRow);

SelectRow _row(WidgetTester tester, int i) =>
    tester.widget<SelectRow>(_rows().at(i));

/// The bulk bar's action named [label].
Finder _action(String label) => find.descendant(
  of: find.byType(SelectBar),
  matching: find.bySemanticsLabel(label),
);

bool _actionOn(WidgetTester tester, String label) {
  final bar = tester.widget<SelectBar>(find.byType(SelectBar));
  return bar.actions.firstWhere((a) => a.label == label).onPressed != null;
}

/// Long-presses the first song of Studio's Songs list.
Future<LibraryApp> _longPressFirstSong(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  await s.showChip('Songs');
  await s.longPress(find.byType(OffbeatTrackRow).first);
  expect(find.byType(SelectModePage), findsOneWidget);
  return s;
}

/// The location of playlist [id] below the Library tab.
String _playlist(LibraryApp s, int id) =>
    ShellScreens.playlist.locationUnder(s.library, {'playlistId': '$id'});

Future<List<MediaId>> _entries(LibraryApp s, int id) async => [
  for (final e in (await s.tester.runAsync(
    () => DriftPlaylistRepository(s.db).entries(id),
  ))!)
    e.trackId,
];

Future<Set<MediaId>> _likes(LibraryApp s) async => {
  for (final like in (await s.tester.runAsync(
    () => DriftLikeRepository(s.db).all(),
  ))!)
    like.trackId,
};

void main() {
  testWidgets('a Studio Songs row\'s long-press opens Select mode over the '
      'dock with that song selected: "1 selected", its length, the bar\'s '
      'four actions', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _longPressFirstSong(tester);

    expect(find.byType(StudioSelectView), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.text('Songs'), findsOneWidget);
    expect(find.text('Select all'), findsOneWidget);
    expect(find.bySemanticsLabel('Leave select mode'), findsOneWidget);
    final first = _row(tester, 0);
    expect(first.selected, isTrue);
    expect(_row(tester, 1).selected, isFalse);
    expect(
      find.textContaining(RegExp(r'^\d+ (min \d+ )?s selected$')),
      findsOneWidget,
    );
    for (final label in [
      'Add to playlist',
      'Play next',
      'Add to queue',
      'Like',
    ]) {
      expect(_action(label), findsOneWidget, reason: label);
    }
    // The checkbox is read as one: checked, with the song's title.
    expect(
      tester.getSemantics(_rows().first),
      matchesSemantics(
        label: '${first.item.track.title}, ${first.item.track.artist}',
        hasCheckedState: true,
        isChecked: true,
        hasEnabledState: true,
        isEnabled: true,
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );

    // Leave: back on the Library, nothing changed.
    await tester.tap(find.bySemanticsLabel('Leave select mode'));
    await s.settleData();
    expect(find.byType(SelectModePage), findsNothing);
    expect(s.location(), s.library);
  });

  testWidgets('a song long-pressed far down the list shows in Select mode, '
      'ticked, with the top bar still there', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    await s.showChip('Songs');
    await tester.drag(s.scroll(), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final row = find.byType(OffbeatTrackRow).at(2);
    final title = tester.widget<OffbeatTrackRow>(row).title;
    await s.longPress(row);

    // On screen (finders skip what is off it).
    final selected = find.byWidgetPredicate(
      (w) => w is SelectRow && w.selected,
    );
    expect(selected, findsOneWidget);
    expect(tester.widget<SelectRow>(selected).item.track.title, title);
    expect(find.text('1 selected'), findsOneWidget);
  });

  testWidgets('taps tick and clear rows; Select all ticks every song, '
      'then reads Select none; with nothing selected the bar is off', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _longPressFirstSong(tester);

    await tester.tap(_rows().at(1));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    await tester.tap(_rows().at(0));
    await tester.tap(_rows().at(1));
    await tester.pumpAndSettle();
    expect(find.text('0 selected'), findsOneWidget);
    expect(find.text('0 s selected'), findsOneWidget);
    for (final label in ['Add to playlist', 'Play next', 'Like']) {
      expect(_actionOn(tester, label), isFalse, reason: label);
    }

    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(find.text('${seedTracks.length} selected'), findsOneWidget);
    expect(find.text('Select none'), findsOneWidget);
    expect(_actionOn(tester, 'Play next'), isTrue);
    await tester.tap(find.text('Select none'));
    await tester.pumpAndSettle();
    expect(find.text('0 selected'), findsOneWidget);
    await s.settleData();
  });

  testWidgets('the Songs list\'s Select opens Select mode with nothing '
      'selected; the row\'s screen-reader action opens it with that song', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    // Not on the other lists.
    expect(find.bySemanticsLabel('Select'), findsNothing);
    await s.showChip('Songs');
    await tester.tap(find.bySemanticsLabel('Select'));
    await s.settleData();
    expect(find.text('0 selected'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Leave select mode'));
    await s.settleData();

    final row = find.byType(OffbeatTrackRow).at(1);
    final title = tester.widget<OffbeatTrackRow>(row).title;
    final wrapper = tester.widget<Semantics>(
      find
          .ancestor(
            of: row,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Semantics && w.properties.customSemanticsActions != null,
            ),
          )
          .first,
    );
    final actions = wrapper.properties.customSemanticsActions!;
    final select = actions.keys.singleWhere((a) => a.label == 'Select');
    actions[select]!();
    await s.settleData();
    expect(find.byType(SelectModePage), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);
    // The song was in view: no scroll, the title still shows.
    expect(
      find.descendant(
        of: find.byType(SelectTitle),
        matching: find.text('Songs'),
      ),
      findsOneWidget,
    );
    final selected = tester
        .widgetList<SelectRow>(_rows())
        .where((r) => r.selected)
        .single;
    expect(selected.item.track.title, title);
  });

  testWidgets('Play next and Add to queue put the selected songs in the '
      'queue, in the list\'s order, then leave Select mode', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _longPressFirstSong(tester);
    final first = _row(tester, 0).item.track;
    final third = _row(tester, 2).item.track;
    await tester.tap(_rows().at(2));
    await tester.pumpAndSettle();

    await tester.tap(_action('Add to queue'));
    await s.settleData();
    expect(find.byType(SelectModePage), findsNothing);
    expect(
      [for (final i in s.app.handler.queue.value) i.id],
      [first.id.value, third.id.value],
    );

    await s.longPress(find.byType(OffbeatTrackRow).at(1));
    final second = _row(tester, 1).item.track;
    await tester.tap(_action('Play next'));
    await s.settleData();
    expect(find.byType(SelectModePage), findsNothing);
    expect([
      for (final i in s.app.handler.queue.value) i.id,
    ], contains(second.id.value));
    expect(s.app.handler.queue.value, hasLength(3));
  });

  testWidgets('Like likes the selected songs and leaves; with every '
      'selected song liked the action reads Unlike (heart filled) and '
      'unlikes them', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _longPressFirstSong(tester);
    final song = _row(tester, 0).item.track;
    final before = await _likes(s);
    expect(before, isNot(contains(song.id)));

    await tester.tap(_action('Like'));
    await s.settleData();
    expect(find.byType(SelectModePage), findsNothing);
    expect(await _likes(s), {...before, song.id});

    await s.longPress(find.byType(OffbeatTrackRow).first);
    expect(_action('Unlike'), findsOneWidget);
    final bar = tester.widget<SelectBar>(find.byType(SelectBar));
    expect(bar.actions.last.selected, isTrue);
    await tester.tap(_action('Unlike'));
    await s.settleData();
    expect(await _likes(s), before);
  });

  testWidgets('Add to playlist opens S-35 for the selected songs (no Liked '
      'songs row: several songs)', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _longPressFirstSong(tester);
    final ids = [_row(tester, 0).item.track.id, _row(tester, 1).item.track.id];
    await tester.tap(_rows().at(1));
    await tester.pumpAndSettle();

    await tester.tap(_action('Add to playlist'));
    await s.settleData();
    final sheet = tester.widget<AddToPlaylistSheet>(
      find.byType(AddToPlaylistSheet),
    );
    expect(sheet.songs, addToPlaylistSongsKey(ids));
    await tester.tap(find.text('Long drive'));
    await s.settleData();
    expect((await _entries(s, 2)).skip(2), ids);
  });

  testWidgets('a playlist\'s Select lists its songs as shown, under its '
      'name; Add songs opens the Library\'s songs with one action, "Add to '
      '<playlist>", which adds them at its end and goes back', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(_playlist(s, 1));
    await s.settleData();
    expect(find.byType(PlaylistPage), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Select'));
    await s.settleData();
    expect(find.text('Monday, gently'), findsOneWidget);
    expect(_rows(), findsNWidgets(4));
    expect(
      [for (var i = 0; i < 4; i++) _row(tester, i).item.track.id],
      [for (final t in seedTracks.take(4)) t.id],
    );
    await tester.tap(find.bySemanticsLabel('Leave select mode'));
    await s.settleData();

    await tester.tap(find.bySemanticsLabel('Add songs'));
    await s.settleData();
    expect(find.byType(StudioSelectView), findsOneWidget);
    expect(find.text('Add songs'), findsOneWidget);
    expect(find.text('0 selected'), findsOneWidget);
    expect(
      tester.widget<SelectBar>(find.byType(SelectBar)).actions.single.label,
      'Add to Monday, gently',
    );
    final picked = [
      _row(tester, 0).item.track.id,
      _row(tester, 3).item.track.id,
    ];
    await tester.tap(_rows().at(3));
    await tester.tap(_rows().at(0));
    await tester.pumpAndSettle();
    await tester.tap(_action('Add to Monday, gently'));
    await s.settleData();
    expect(find.byType(SelectModePage), findsNothing);
    expect(find.byType(PlaylistPage), findsOneWidget);
    expect(await _entries(s, 1), [
      for (final t in seedTracks.take(4)) t.id,
      ...picked,
    ]);
  });

  testWidgets('a smart playlist has no Add songs (its songs come from its '
      'rules)', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(_playlist(s, 4));
    await s.settleData();
    expect(find.byType(PlaylistPage), findsOneWidget);
    expect(find.bySemanticsLabel('Add songs'), findsNothing);
  });

  testWidgets('a playlist\'s Select adds Remove in danger (owner decision '
      '2026-12-02): it takes the selected songs out, leaves, and Undo puts '
      'them back at their places', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(_playlist(s, 1));
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('Select'));
    await s.settleData();

    final bar = tester.widget<SelectBar>(find.byType(SelectBar));
    expect(
      [for (final a in bar.actions) a.label],
      ['Add to playlist', 'Play next', 'Add to queue', 'Like', 'Remove'],
    );
    final remove = bar.actions.last;
    expect(remove.danger, isTrue);
    expect(_actionOn(tester, 'Remove'), isFalse);
    final context = tester.element(find.byType(SelectBar));
    final danger = ControlColors.of(context).tokens.danger;
    await tester.tap(_rows().at(1));
    await tester.tap(_rows().at(3));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OffbeatIcon>(
            find.descendant(
              of: _action('Remove'),
              matching: find.byType(OffbeatIcon),
            ),
          )
          .color,
      danger,
    );

    await tester.tap(_action('Remove'));
    await s.settleData();
    expect(find.byType(SelectModePage), findsNothing);
    expect(find.byType(PlaylistPage), findsOneWidget);
    expect(await _entries(s, 1), [seedTracks[0].id, seedTracks[2].id]);
    expect(find.text('Removed 2 songs from Monday, gently'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await s.settleData();
    expect(await _entries(s, 1), [for (final t in seedTracks.take(4)) t.id]);
  });

  testWidgets('Liked songs\' Select: Remove unlikes the selected songs', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(
      ShellScreens.playlist.locationUnder(s.library, {
        'playlistId': ShellScreens.likedSongsId,
      }),
    );
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('Select'));
    await s.settleData();
    final first = _row(tester, 0).item.track.id;
    await tester.tap(_rows().at(0));
    await tester.pumpAndSettle();
    await tester.tap(_action('Remove'));
    await s.settleData();
    expect(await _likes(s), isNot(contains(first)));
    expect(find.text('Removed 1 song from Liked songs'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await s.settleData();
    expect(await _likes(s), contains(first));
  });

  testWidgets('no Remove on a smart playlist (its songs come from its rule) '
      'or on the Library\'s Songs (that would delete files)', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.studio);
    await s.tester.runAsync(
      () => DriftSmartPlaylistRuleRepository(s.db).save(
        SmartPlaylistRule(playlistId: 4, conditions: const [LikedCondition()]),
      ),
    );
    s.router.go(_playlist(s, 4));
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('Select'));
    await s.settleData();
    expect(_rows(), findsWidgets);
    expect(_action('Remove'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Leave select mode'));
    await s.settleData();

    s.router.go(s.library);
    await s.settleData();
    await s.showChip('Songs');
    await tester.tap(find.bySemanticsLabel('Select'));
    await s.settleData();
    expect(_action('Remove'), findsNothing);
    expect(
      tester.widget<SelectBar>(find.byType(SelectBar)).actions,
      hasLength(4),
    );
  });

  testWidgets('Simple: no Select mode on the Library\'s songs or a '
      'playlist\'s; Add songs opens Simple\'s layout, which adds', (
    tester,
  ) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.simple);
    await s.showChip('Songs');
    // No Select button, and a long-press is only a tap (no select action).
    expect(find.bySemanticsLabel('Select'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.customSemanticsActions?.keys.any(
                  (a) => a.label == 'Select',
                ) ??
                false),
      ),
      findsNothing,
    );

    s.router.go(_playlist(s, 2));
    await s.settleData();
    expect(find.bySemanticsLabel('Select'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Add songs'));
    await s.settleData();
    expect(find.byType(SimpleSelectView), findsOneWidget);
    final row = tester.widget<SelectRow>(_rows().first);
    expect(row.look.lengths, isFalse);
    final id = row.item.track.id;
    await tester.tap(_rows().first);
    await tester.pumpAndSettle();
    await tester.tap(_action('Add to Long drive'));
    await s.settleData();
    expect((await _entries(s, 2)).last, id);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('Select mode at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale: no overflow, every target '
          'at least 48', (tester) async {
        setScreen(tester, size, scale);
        await _longPressFirstSong(tester);
        expect(tester.takeException(), isNull);
        for (final button in tester.widgetList<OffbeatIconButton>(
          find.descendant(
            of: find.byType(SelectModePage),
            matching: find.byType(OffbeatIconButton),
          ),
        )) {
          expect(button.size, greaterThanOrEqualTo(44));
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      });
    }
  }
}
