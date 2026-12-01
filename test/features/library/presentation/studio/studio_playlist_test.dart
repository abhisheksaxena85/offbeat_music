// WI-035 session 1: Studio's Playlist (S-21, `B-S21-Playlist`) in the app,
// on the seeded library ("Monday, gently", playlist 1: the first four
// songs of album 0): the artboard's copy without download and
// collaborators (ADR-008), 52 px rows with length and "more", the sort row
// and sheet (Play follows the order shown; songs drag only in the custom
// order), a daily mix opened as `playlist/mix:<id>` (read-only, the mix as
// the queue's source, WI-055), a mix that is not among today's, and the
// layout at two phone sizes and two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/app/shells/studio/studio_dock.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/design/components/music/track_time.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_sections_controller.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_parts.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_playlist_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

const int _monday = 1;

Future<LibraryApp> _open(
  WidgetTester tester, {
  String playlistId = '$_monday',
  LibraryApp? app,
}) async {
  final s = app ?? await LibraryApp.launch(tester, AppMode.studio);
  s.router.go(
    ShellScreens.playlist.locationUnder(s.library, {'playlistId': playlistId}),
  );
  await s.settleData();
  expect(find.byType(StudioPlaylistView), findsOneWidget);
  return s;
}

String _title(int n) => seedTrack(0, n).title;

Finder _row(String title) => find.widgetWithText(OffbeatTrackRow, title);

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

List<String> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<OffbeatTrackRow>(
    find.byType(OffbeatTrackRow),
  ))
    row.title,
];

void main() {
  testWidgets("the artboard's parts: 120 px cover, title, songs and length, "
      '48 px Play and Shuffle, the sort row, 52 px rows with length and '
      'more; no download, no collaborators', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _open(tester);

    final cover = tester.widget<PlaylistCover>(find.byType(PlaylistCover));
    expect(cover.size, 120);
    expect(find.text('Monday, gently'), findsOneWidget);
    expect(find.text('4 songs, 10 min'), findsOneWidget);
    expect(tester.getSize(_pill('Play')).height, 48);
    expect(tester.getSize(_pill('Shuffle')).height, 48);
    expect(find.text('Custom order'), findsOneWidget);
    expect(find.bySemanticsLabel('Download playlist'), findsNothing);
    expect(find.text('Invite'), findsNothing);
    expect(find.textContaining('add to this'), findsNothing);

    final first = tester.widget<OffbeatTrackRow>(_row(_title(0)));
    expect(first.trailing, OffbeatTrackTrailing.both);
    expect(first.density, OffbeatRowDensity.studio);
    expect(tester.getSize(_row(_title(0))).height, 52);
    expect(
      find.descendant(
        of: _row(_title(0)),
        matching: find.text(formatTrackTime(seedTrack(0, 0).duration)),
      ),
      findsOneWidget,
    );
    expect(find.byType(ReorderableDelayedDragStartListener), findsNWidgets(4));
  });

  testWidgets('sort: the sheet lists the orders; A to Z sorts the rows (no '
      'drag then) and Play follows the order shown; back to Custom order', (
    tester,
  ) async {
    final s = await _open(tester);

    await tester.tap(find.text('Custom order'));
    await tester.pumpAndSettle();
    expect(find.text('Sort by'), findsOneWidget);
    for (final label in ['A to Z', 'Artist', 'Album', 'Date added']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('A to Z'));
    await tester.pumpAndSettle();

    final titles = [for (var n = 0; n < 4; n++) _title(n)]..sort(compareText);
    expect(_rows(tester), titles);
    expect(find.text('A to Z'), findsOneWidget, reason: 'the sort row');
    expect(find.byType(ReorderableDelayedDragStartListener), findsNothing);

    await tester.tap(_pill('Play'));
    await s.settlePlayback();
    expect([for (final item in s.app.handler.queue.value) item.title], titles);
    expect(s.app.handler.queueSource, const PlaylistPlaySource(_monday));
    await s.stopPlayback();

    await tester.tap(find.text('A to Z'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom order').last);
    await tester.pumpAndSettle();
    expect(_rows(tester), [for (var n = 0; n < 4; n++) _title(n)]);
  });

  testWidgets('a daily mix (playlist/mix:<id>): its title, "Made for you", '
      'read-only (no sort, drag or swipe); Play starts it as the mix', (
    tester,
  ) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    final mixes = (await tester.runAsync(
      () => s.container.read(homeDailyMixesProvider.future),
    ))!;
    expect(mixes, isNotEmpty);
    final mix = mixes.first;
    await _open(
      tester,
      app: s,
      playlistId: ShellScreens.dailyMixPlaylistId(mix.id),
    );

    expect(find.text('Made for you'), findsOneWidget);
    expect(find.textContaining(' mix'), findsWidgets);
    expect(find.text('Custom order'), findsNothing);
    expect(find.byType(ReorderableDelayedDragStartListener), findsNothing);
    expect(find.byType(Dismissible), findsNothing);
    expect(_rows(tester).first, mix.tracks.first.title);

    await tester.tap(_pill('Play'));
    await s.settlePlayback();
    expect(s.app.handler.queueSource, DailyMixPlaySource(mix.id));
    expect(
      [for (final item in s.app.handler.queue.value) item.id],
      [for (final track in mix.tracks) track.id.value],
    );
    await s.stopPlayback();
  });

  testWidgets('a mix that is not among today\'s: the mix gone block', (
    tester,
  ) async {
    await _open(
      tester,
      playlistId: ShellScreens.dailyMixPlaylistId('genre:no such genre'),
    );
    expect(find.text("This mix isn't here any more"), findsOneWidget);
    expect(
      find.text("Daily mixes change every day. Today's are on Home."),
      findsOneWidget,
    );
  });

  testWidgets('the undo bar sits above the dock', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _open(tester);
    await tester.drag(_row(_title(0)), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await LibraryApp.settle(tester);
    final bar = tester.getRect(find.byType(PlaylistUndoBar));
    expect(bar.bottom, lessThan(tester.getRect(find.byType(StudioDock)).top));
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('layout ${size.width.toInt()} × ${size.height.toInt()}, '
          'text × $scale: no overflow', (tester) async {
        setScreen(tester, size, scale);
        await _open(tester);
        expect(tester.takeException(), isNull);
        final scroll = find.descendant(
          of: find.byType(StudioPlaylistView),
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
