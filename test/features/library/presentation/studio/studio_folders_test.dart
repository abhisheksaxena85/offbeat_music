// WI-045 session 1: Studio's Folders (S-24, `B-S24-Folders`) in the app, on
// the seeded library (internal storage and a card): the volumes, moving
// down and back up (top bar and system Back), the crumbs and counts, Play
// folder (every song below, in folder order), a file playing the folder
// from it and opening Track options, leaving a folder out (the library is
// scanned again without it) and taking it back, and the layout at two
// phone sizes and two text sizes.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/data/source/folder_choices.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_folders_view.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

const String _mira = 'external_primary/Music/Mira Solanke';

Future<LibraryApp> _openFolders(
  WidgetTester tester, {
  bool onPhone = false,
}) async {
  final s = await LibraryApp.launch(tester, AppMode.studio, onPhone: onPhone);
  s.router.go(ShellScreens.folders.locationUnder(s.library));
  await s.settleData();
  expect(find.byType(StudioFoldersView), findsOneWidget);
  return s;
}

FoldersViewData _data(WidgetTester tester) =>
    tester.widget<StudioFoldersView>(find.byType(StudioFoldersView)).data;

Future<void> _open(LibraryApp s, String title) async {
  final row = find.widgetWithText(OffbeatListRow, title);
  await s.tester.scrollUntilVisible(
    row,
    120,
    scrollable: find.descendant(
      of: find.byType(StudioFoldersView),
      matching: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    ),
  );
  // A row built below the screen (cache extent) counts as found.
  await s.tester.ensureVisible(row.first);
  await s.tester.pumpAndSettle();
  await s.tester.tap(row.first);
  await s.settleData();
}

Future<void> _back(LibraryApp s) async {
  await s.tester.tap(find.bySemanticsLabel('Back'));
  await s.settleData();
}

Future<int> _storedTracks(LibraryApp s, [String? below]) async =>
    (await s.tester.runAsync(() async {
      final rows = await s.db
          .customSelect(
            below == null
                ? 'SELECT COUNT(*) AS n FROM tracks'
                : "SELECT COUNT(*) AS n FROM tracks WHERE folder_path = ?1 "
                      "OR (folder_path >= ?1 || '/' "
                      "AND folder_path < ?1 || '0')",
            variables: [if (below != null) Variable.withString(below)],
          )
          .getSingle();
      return rows.read<int>('n');
    }))!;

void main() {
  testWidgets('starts at the volumes; moving down shows crumbs, counts, '
      'folders with their artist and files with format and size; Back goes '
      'up one folder, then leaves', (tester) async {
    final s = await _openFolders(tester);

    var data = _data(tester);
    expect(data.title, 'Folders');
    expect(data.crumbs, isEmpty);
    expect(data.included, isNull);
    expect(data.entries.map((e) => e.title), ['Phone', 'SD card']);
    expect(find.widgetWithText(OffbeatPillButton, 'Play folder'), findsNothing);

    await _open(s, 'Phone');
    await _open(s, 'Music');
    data = _data(tester);
    expect(data.crumbs, ['Phone', 'Music']);
    expect(data.summary, '9 folders');
    expect(
      data.entries.map((e) => e.title),
      containsAll(['Mira Solanke', 'Demos', 'Élan Vital']),
    );
    expect(
      data.entries.firstWhere((e) => e.title == 'Mira Solanke').subtitle,
      'Mira Solanke, 30 songs',
    );

    await _open(s, 'Mira Solanke');
    await _open(s, seedAlbums[0]);
    data = _data(tester);
    expect(data.title, seedAlbums[0]);
    expect(data.crumbs, ['Phone', 'Music', 'Mira Solanke', seedAlbums[0]]);
    expect(data.summary, '10 songs');
    expect(data.included, isTrue);
    final files = data.entries.whereType<FoldersFileEntry>().toList();
    expect(files, hasLength(10));
    expect(files.first.title, startsWith('01 '));
    expect(files.first.subtitle, startsWith('FLAC'));
    expect(find.text('Phone'), findsOneWidget); // first crumb
    expect(tester.getSize(find.byType(OffbeatListRow).first).height, 52);
    expect(
      tester.getSize(find.widgetWithText(OffbeatPillButton, 'Play folder')),
      isA<Size>().having((size) => size.height, 'height', 48),
    );

    // The top bar's Back: up one folder.
    await _back(s);
    expect(_data(tester).title, 'Mira Solanke');
    // The system's Back too.
    await tester.binding.handlePopRoute();
    await s.settleData();
    expect(_data(tester).title, 'Music');
    await _back(s);
    await _back(s);
    expect(_data(tester).title, 'Folders');
    // At the first level, Back leaves the screen.
    await _back(s);
    expect(find.byType(StudioFoldersView), findsNothing);
    expect(s.location(), s.library);
  });

  testWidgets('Play folder plays every song below the folder, the folder\'s '
      'own first, then its folders A to Z', (tester) async {
    final s = await _openFolders(tester);
    await _open(s, 'Phone');
    await _open(s, 'Music');
    await _open(s, 'Mira Solanke');

    await tester.tap(find.widgetWithText(OffbeatPillButton, 'Play folder'));
    await s.settlePlayback();

    final queue = s.app.handler.queue.value;
    expect(queue, hasLength(30));
    expect(s.app.handler.queueSource, PlaySource.other);
    final albums = [seedAlbums[0], seedAlbums[1], seedAlbums[2]]
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    expect(queue.first.album, albums.first);
    expect(queue.last.album, albums.last);
    await s.stopPlayback();
  });

  testWidgets('a file plays its folder from it; its "more" opens Track '
      'options', (tester) async {
    final s = await _openFolders(tester);
    await _open(s, 'Phone');
    await _open(s, 'Music');
    await _open(s, 'Mira Solanke');
    await _open(s, seedAlbums[0]);

    final third = _data(tester).entries
        .whereType<FoldersFileEntry>()
        .toList()[2];
    await tester.tap(find.widgetWithText(OffbeatListRow, third.title));
    await s.settlePlayback();
    expect(s.app.handler.queue.value, hasLength(10));
    expect(s.app.handler.playbackState.value.queueIndex, 2);
    await s.settleData();
    expect(
      _data(tester).entries.whereType<FoldersFileEntry>().toList()[2].current,
      isTrue,
    );
    await s.stopPlayback();

    await tester.tap(find.bySemanticsLabel('More options for ${third.title}'));
    await s.settleData();
    // Above the shell, as from every list (WI-038).
    expect(
      s.location(),
      Uri.decodeComponent(
        ShellScreens.trackOptions.locationUnder(s.library, {
          'trackId': seedTrackId(0, 2).value,
        }),
      ),
    );
  });

  testWidgets('leaving a folder out stores the rule and scans the library '
      'without it; taking it back brings its songs back (AC1)', (tester) async {
    final s = await _openFolders(tester, onPhone: true);
    expect(await _storedTracks(s), 240);
    await _open(s, 'Phone');
    await _open(s, 'Music');
    await _open(s, 'Mira Solanke');
    expect(_data(tester).included, isTrue);

    await tester.tap(
      find.widgetWithText(OffbeatSwitchRow, 'Include in library'),
    );
    await s.settleData();
    await s.settleData();

    expect(s.container.read(excludedFoldersSettingProvider), {_mira});
    expect(await _storedTracks(s, _mira), 0);
    expect(await _storedTracks(s), 210);
    var data = _data(tester);
    expect(data.included, isFalse);
    expect(data.summary, 'Left out of your library');
    expect(data.entries, isEmpty);
    expect(find.widgetWithText(OffbeatPillButton, 'Play folder'), findsNothing);

    // Still listed one level up, so it can be taken back in.
    await _back(s);
    data = _data(tester);
    expect(
      data.entries.firstWhere((e) => e.title == 'Mira Solanke').subtitle,
      'Left out of your library',
    );

    await _open(s, 'Mira Solanke');
    await tester.tap(
      find.widgetWithText(OffbeatSwitchRow, 'Include in library'),
    );
    await s.settleData();
    await s.settleData();

    expect(s.container.read(excludedFoldersSettingProvider), isEmpty);
    expect(await _storedTracks(s), 240);
    data = _data(tester);
    expect(data.included, isTrue);
    expect(data.summary, '3 folders');
    expect(s.container.read(folderChoicesProvider).isEmpty, isTrue);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out without overflow at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale', (tester) async {
        setScreen(tester, size, scale);
        final s = await _openFolders(tester);
        await _open(s, 'Phone');
        await _open(s, 'Music');
        await _open(s, 'Mira Solanke');
        await _open(s, seedAlbums[0]);
        expect(tester.takeException(), isNull);
        expect(find.text('Play folder'), findsOneWidget);
        expect(find.text('Include in library'), findsOneWidget);
      });
    }
  }
}
