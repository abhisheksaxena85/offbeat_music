// WI-033 session 2: Studio's Library (S-13 `B-S13-Library`) in the app, on
// fakes with WI-023's seeded library (`library_app.dart`). AC1 for Studio:
// the type chips with Folders (no Downloads, ADR-008), the sort sheet, the
// grid toggle, pins in the grid, song lengths, Studio's row density, and
// the layout at 360 × 640 and 430 × 932 with text × 1 and × 2, as a list
// and as a grid.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/library/data/drift_library_listings.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

void main() {
  late LibraryApp s;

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
  bool gridOn(WidgetTester tester) => tester
      .widget<OffbeatIconButton>(
        find.widgetWithIcon(OffbeatIconButton, OffbeatIcons.layoutGrid),
      )
      .selected!;

  Future<void> openSort(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Sort'));
    await tester.pumpAndSettle();
    expect(find.byType(LibrarySortSheet), findsOneWidget);
  }

  List<String> sortOptions(WidgetTester tester) => [
    for (final item in tester.widgetList<LibrarySheetItem>(
      find.byType(LibrarySheetItem),
    ))
      item.label,
  ];

  String? sortPicked(WidgetTester tester) => tester
      .widgetList<LibrarySheetItem>(find.byType(LibrarySheetItem))
      .where((item) => item.selected!)
      .single
      .label;

  group('S-13 Library', () {
    testWidgets('heading in display-m with Sort, Show as grid and New '
        'playlist (no Select yet: WI-046); chips with Folders, no '
        'Downloads', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.studio);

      final heading = tester.widget<Text>(find.text('Library').first);
      expect(heading.style!.fontSize, 26, reason: 'display-m');
      expect(find.bySemanticsLabel('Sort'), findsOneWidget);
      expect(find.bySemanticsLabel('Show as grid'), findsOneWidget);
      expect(find.bySemanticsLabel('New playlist'), findsOneWidget);
      expect(find.bySemanticsLabel('Select'), findsNothing);
      expect(chipLabels(tester), [
        'Playlists',
        'Albums',
        'Artists',
        'Songs',
        'Folders',
      ]);
      expect(find.text('Downloads'), findsNothing);
      // 52 px rows with 40 px sleeves (Studio).
      expect(
        tester
            .getSize(
              find
                  .descendant(
                    of: find.byType(OffbeatListRow).first,
                    matching: find.byType(OffbeatArtwork),
                  )
                  .first,
            )
            .width,
        40,
      );
    });

    testWidgets('Folders opens the folder browser (S-24)', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.studio);

      final folders = find.widgetWithText(OffbeatChip, 'Folders');
      await tester.ensureVisible(folders);
      await tester.pumpAndSettle();
      await tester.tap(folders);
      await tester.pumpAndSettle();
      expect(s.location(), '${s.library}/folders');
      expect(s.choices.list, LibraryList.playlists, reason: 'not a list');
    });

    testWidgets('Songs show their length before More options', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.studio);

      await s.showChip('Songs');
      final row = tester.widget<OffbeatTrackRow>(
        find.byType(OffbeatTrackRow).first,
      );
      expect(row.trailing, OffbeatTrackTrailing.both);
      expect(row.duration, isNotNull);
    });
  });

  group('sort sheet', () {
    testWidgets('offers the shown list\'s orders, the current one checked; '
        'picking one closes the sheet and reorders the list', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.studio);
      await s.showChip('Albums');

      await openSort(tester);
      expect(find.text('Sort by'), findsOneWidget);
      expect(sortOptions(tester), ['Recent', 'A to Z', 'Artist', 'Date added']);
      expect(sortPicked(tester), 'Recent');
      expect(
        find.descendant(
          of: find.widgetWithText(LibrarySheetItem, 'Recent'),
          matching: find.byIcon(OffbeatIcons.check),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('A to Z'));
      await s.settleData();
      expect(find.byType(LibrarySortSheet), findsNothing);
      expect(s.choices.sortOf(LibraryList.albums), LibrarySort.alphabetical);
      final expected = (await tester.runAsync(
        () => DriftLibraryListings(s.db).albums(LibrarySort.alphabetical).first,
      ))!;
      expect(rowTitles(tester).take(5), [
        for (final album in expected.take(5)) album.title,
      ]);

      await openSort(tester);
      expect(sortPicked(tester), 'A to Z');
    });

    testWidgets('each list keeps its own order; Artists has no Artist '
        'order', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.studio);
      await s.showChip('Songs');
      await openSort(tester);
      await tester.tap(find.text('Date added'));
      await s.settleData();

      await s.showChip('Artists');
      await openSort(tester);
      expect(sortOptions(tester), ['Recent', 'A to Z', 'Date added']);
      expect(sortPicked(tester), 'Recent');
      await tester.tapAt(const Offset(195, 100)); // The scrim closes it.
      await tester.pumpAndSettle();
      expect(find.byType(LibrarySortSheet), findsNothing);

      await s.showChip('Songs');
      await openSort(tester);
      expect(sortPicked(tester), 'Date added');
    });
  });

  group('grid toggle', () {
    testWidgets('shows the list as tiles, three a row, and back', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.studio);
      expect(gridOn(tester), isFalse);

      await tester.tap(find.bySemanticsLabel('Show as grid'));
      await s.settleData();
      expect(gridOn(tester), isTrue);
      expect(s.choices.layout, LibraryLayout.grid);
      expect(find.byType(OffbeatListRow), findsNothing);
      final tiles = tester
          .widgetList<LibraryTile>(find.byType(LibraryTile))
          .toList();
      expect(tiles.first.entry.title, 'Liked songs');
      expect(tiles.first.showSubtitle, isTrue);
      expect(find.text('Playlist, 4 songs'), findsWidgets);
      expect(
        tester.getSize(find.byType(OffbeatArtwork).first),
        const Size(108, 108),
      );

      // Albums and songs as tiles too; a song tile plays.
      await s.showChip('Albums');
      expect(find.byType(LibraryTile), findsWidgets);
      expect(find.byType(OffbeatListRow), findsNothing);
      await s.showChip('Songs');
      final songTile = tester.widget<LibraryTile>(
        find.byType(LibraryTile).first,
      );
      await tester.tap(find.byWidget(songTile));
      await s.settlePlayback();
      expect(s.app.handler.mediaItem.value?.title, songTile.entry.title);
      await s.stopPlayback();

      await tester.scrollUntilVisible(
        find.bySemanticsLabel('Show as grid'),
        -300,
        scrollable: s.scroll(),
      );
      // Wholly on screen (scrolling stops once part of it shows).
      await tester.ensureVisible(find.bySemanticsLabel('Show as grid'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Show as grid'));
      await s.settleData();
      expect(gridOn(tester), isFalse);
      expect(find.byType(OffbeatTrackRow), findsWidgets);
    });

    testWidgets('a long-press on a grid tile pins it', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await LibraryApp.launch(tester, AppMode.studio);
      await tester.tap(find.bySemanticsLabel('Show as grid'));
      await s.settleData();
      await s.showChip('Artists');

      await s.longPress(find.widgetWithText(LibraryTile, seedArtists[0]));
      expect(await s.storedPins(), [ArtistPin(seedArtistId(1))]);
      expect(find.text('Pinned'), findsOneWidget);
    });
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        final at =
            '${size.width.toInt()} × ${size.height.toInt()}, text × '
            '$scale';
        testWidgets('$at: every list, as a list and as a grid, and the sort '
            'sheet lay out without overflow', (tester) async {
          setScreen(tester, size, scale);
          s = await LibraryApp.launch(
            tester,
            AppMode.studio,
            pins: [
              const LikedSongsPin(),
              AlbumPin(seedAlbumId(4)),
              ArtistPin(seedArtistId(5)),
              const PlaylistPin(1),
            ],
          );
          expect(tester.takeException(), isNull, reason: 'Playlists');
          for (final grid in [false, true]) {
            if (grid) {
              await tester.scrollUntilVisible(
                find.bySemanticsLabel('Show as grid'),
                -300,
                scrollable: s.scroll(),
              );
              await tester.tap(find.bySemanticsLabel('Show as grid'));
              await s.settleData();
            }
            for (final label in ['Playlists', 'Albums', 'Artists', 'Songs']) {
              await s.showChip(label);
              await tester.drag(s.scroll(), const Offset(0, -400));
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: '$label${grid ? ' grid' : ''}',
              );
            }
          }
          await tester.scrollUntilVisible(
            find.bySemanticsLabel('Sort'),
            -300,
            scrollable: s.scroll(),
          );
          await openSort(tester);
          expect(tester.takeException(), isNull, reason: 'sort sheet');
        });
      }
    }
  });
}
