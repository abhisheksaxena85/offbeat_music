// WI-033 session 2: Simple's Library (S-13 `A-S13-Library`) in the app, on
// fakes with WI-023's seeded library (`library_app.dart`). AC1 for Simple:
// the type chips (no Downloaded, ADR-008; no Folders), no sort or grid,
// pins (long-press, the options sheet, the screen reader's action), rows
// opening their screens, songs playing, and the layout at 360 × 640 and
// 430 × 932 with text × 1 and × 2.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

void main() {
  late LibraryApp s;

  Finder chip(String label) => find.widgetWithText(OffbeatChip, label);
  List<String> chipLabels(WidgetTester tester) => [
    for (final c in tester.widgetList<OffbeatChip>(find.byType(OffbeatChip)))
      c.label,
  ];
  List<String> rowTitles(WidgetTester tester) => [
    for (final r in tester.widgetList<OffbeatListRow>(
      find.byType(OffbeatListRow),
    ))
      r.title,
  ];

  group('S-13 Library', () {
    testWidgets('heading in display-l with New playlist; four chips, '
        'Playlists selected; no Downloaded, Folders, Sort or grid', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.simple);

      final heading = tester.widget<Text>(find.text('Library').first);
      expect(heading.style!.fontSize, 34, reason: 'display-l');
      expect(find.bySemanticsLabel('New playlist'), findsOneWidget);
      expect(chipLabels(tester), ['Playlists', 'Albums', 'Artists', 'Songs']);
      expect(tester.widget<OffbeatChip>(chip('Playlists')).selected, isTrue);
      expect(find.text('Downloaded'), findsNothing);
      expect(find.text('Folders'), findsNothing);
      expect(find.bySemanticsLabel('Sort'), findsNothing);
      expect(find.bySemanticsLabel('Show as grid'), findsNothing);
      // Nothing pinned yet: no Pinned row.
      expect(find.text('Pinned'), findsNothing);

      // WI-035: Simple's New playlist is the name sheet over the Library.
      await tester.tap(find.bySemanticsLabel('New playlist'));
      await tester.pumpAndSettle();
      expect(find.text('Playlist name'), findsOneWidget);
      expect(s.location(), s.library);
    });

    testWidgets('Playlists: Liked songs first while unpinned, then the '
        'playlists, most recently changed first; rows open them', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.simple);

      expect(rowTitles(tester), [
        'Liked songs',
        'Late shift',
        'Monday, gently',
        'rain on the window',
        'Long drive',
      ]);
      expect(find.text('Playlist, 4 songs'), findsNWidgets(2));
      expect(find.text('Smart playlist'), findsOneWidget);
      expect(find.text('Playlist, 2 songs'), findsOneWidget);
      // 60 px rows with 48 px sleeves (Simple).
      expect(
        tester.getSize(find.byType(OffbeatListRow).first).height,
        greaterThanOrEqualTo(60),
      );

      await tester.tap(find.text('Liked songs'));
      await tester.pumpAndSettle();
      expect(s.location(), '${s.library}/playlist/liked');
      s.router.go(s.library);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Long drive'));
      await tester.pumpAndSettle();
      expect(s.location(), '${s.library}/playlist/2');
    });

    testWidgets('a chip shows its list: albums and artists open their '
        'screens', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.simple);

      await s.showChip('Albums');
      expect(s.choices.list, LibraryList.albums);
      expect(tester.widget<OffbeatChip>(chip('Albums')).selected, isTrue);
      expect(find.textContaining('Album by '), findsWidgets);
      final firstAlbum = rowTitles(tester).first;
      await tester.tap(find.text(firstAlbum));
      await tester.pumpAndSettle();
      expect(s.location(), startsWith('${s.library}/album/ms:'));
      s.router.go(s.library);
      await s.settleData();

      await s.showChip('Artists');
      expect(find.textContaining(RegExp(r'^Artist, \d+ songs$')), findsWidgets);
      expect(rowTitles(tester), containsAll(seedArtists.take(3)));
      await tester.tap(find.text(seedArtists.first));
      await tester.pumpAndSettle();
      expect(s.location(), '${s.library}/artist/${seedArtistId(1).value}');
    });

    testWidgets('Songs: a row plays the list from that song; More options '
        'opens Track options', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.simple);

      await s.showChip('Songs');
      final rows = tester
          .widgetList<OffbeatTrackRow>(find.byType(OffbeatTrackRow))
          .toList();
      expect(rows, isNotEmpty);
      expect(rows.first.trailing, OffbeatTrackTrailing.more);
      final second = rows[1].title;
      // WI-055: whatever came before, the Songs list starts from other.
      await s.app.handler.setQueue(const [], source: PlaySource.liked);
      await tester.tap(find.text(second));
      await s.settlePlayback();
      expect(s.app.handler.queueSource, PlaySource.other);
      expect(s.app.handler.queue.value, hasLength(240));
      expect(s.app.handler.playbackState.value.queueIndex, 1);
      expect(s.app.handler.mediaItem.value?.title, second);
      await s.stopPlayback();

      await tester.tap(
        find.bySemanticsLabel('More options for ${rows.first.title}'),
      );
      await tester.pumpAndSettle();
      expect(s.location(), startsWith('${s.library}/track/'));
    });
  });

  group('pins', () {
    testWidgets('the Pinned row shows the pins oldest first, three a row, '
        'and opens them', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(
        tester,
        AppMode.simple,
        pins: [
          const LikedSongsPin(),
          AlbumPin(seedAlbumId(0)),
          const PlaylistPin(2),
        ],
      );

      expect(find.text('Pinned'), findsOneWidget);
      final tiles = tester
          .widgetList<LibraryTile>(find.byType(LibraryTile))
          .toList();
      expect(
        [for (final t in tiles) t.entry.title],
        ['Liked songs', seedAlbums[0], 'Long drive'],
      );
      // 108 px sleeves on a 390 px screen, as drawn.
      expect(
        tester.getSize(find.byType(OffbeatArtwork).first),
        const Size(108, 108),
      );
      // Liked songs is pinned, so it does not lead the list.
      expect(find.widgetWithText(OffbeatListRow, 'Liked songs'), findsNothing);
      // A pinned playlist stays in the list too, as drawn.
      expect(find.widgetWithText(OffbeatListRow, 'Long drive'), findsOneWidget);

      await tester.tap(find.widgetWithText(LibraryTile, seedAlbums[0]));
      await tester.pumpAndSettle();
      expect(s.location(), '${s.library}/album/${seedAlbumId(0).value}');
    });

    testWidgets('a long-press pins a row; a long-press on its tile unpins '
        'it', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.simple);

      await s.longPress(find.widgetWithText(OffbeatListRow, 'Long drive'));
      expect(await s.storedPins(), [const PlaylistPin(2)]);
      expect(find.text('Pinned'), findsOneWidget);
      expect(find.widgetWithText(LibraryTile, 'Long drive'), findsOneWidget);

      await s.longPress(find.widgetWithText(LibraryTile, 'Long drive'));
      expect(await s.storedPins(), isEmpty);
      expect(find.text('Pinned'), findsNothing);
    });

    testWidgets('More options opens the item\'s sheet: Pin, then Unpin', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.simple);

      await tester.tap(find.bySemanticsLabel('More options for Late shift'));
      await tester.pumpAndSettle();
      expect(find.byType(LibraryEntrySheet), findsOneWidget);
      expect(find.text('Pin'), findsOneWidget);
      await tester.tap(find.text('Pin'));
      await s.settleData();
      expect(find.byType(LibraryEntrySheet), findsNothing);
      expect(await s.storedPins(), [const PlaylistPin(4)]);

      await tester.tap(
        find.bySemanticsLabel('More options for Late shift').last,
      );
      await tester.pumpAndSettle();
      expect(find.text('Unpin'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(LibraryEntrySheet), findsNothing);
      expect(await s.storedPins(), [const PlaylistPin(4)]);
    });

    testWidgets('screen readers get Pin / Unpin as an action', (tester) async {
      final semantics = tester.ensureSemantics();
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.simple);

      final row = find.widgetWithText(OffbeatListRow, 'Monday, gently');
      final node = tester.getSemantics(
        find.ancestor(of: row, matching: find.byType(LibraryPinGesture)).first,
      );
      final actions = node.getSemanticsData().customSemanticsActionIds!;
      expect(
        actions.map((id) => CustomSemanticsAction.getAction(id)!.label),
        contains('Pin'),
      );
      semantics.dispose();
    });
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        final at =
            '${size.width.toInt()} × ${size.height.toInt()}, text × '
            '$scale';
        testWidgets('$at: every list lays out without overflow', (
          tester,
        ) async {
          setScreen(tester, size, scale);
          s = await LibraryApp.launch(
            tester,
            AppMode.simple,
            pins: [
              const LikedSongsPin(),
              AlbumPin(seedAlbumId(2)),
              ArtistPin(seedArtistId(3)),
            ],
          );
          expect(tester.takeException(), isNull, reason: 'Playlists');
          for (final label in ['Albums', 'Artists', 'Songs']) {
            await s.showChip(label);
            await tester.drag(s.scroll(), const Offset(0, -400));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: label);
          }
          await tester.tap(
            find.bySemanticsLabel(RegExp('^More options')).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'Track options');
        });
      }
    }
  });
}
