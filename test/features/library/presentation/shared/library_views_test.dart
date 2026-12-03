// WI-033 session 2: both Library layouts given their content directly
// (no app): while loading, after a failure ("Try again"), the empty Library
// per access state (session 3), and the sort sheet's check mark in text-1,
// not the accent (design-direction.md §2.2).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/domain/library_sort.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_access_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_library_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_library_view.dart';

import '../../../../design/components/controls/harness.dart';

void main() {
  late List<String> calls;

  LibraryActions actions() => LibraryActions(
    onShowList: (list) => calls.add('show ${list.name}'),
    onOpenFolders: () => calls.add('folders'),
    onNewPlaylist: () => calls.add('new playlist'),
    onSort: () => calls.add('sort'),
    onToggleLayout: () => calls.add('grid'),
    onOpen: (target) => calls.add('open $target'),
    onOptions: (entry) => calls.add('options ${entry.title}'),
    onTogglePin: (entry) => calls.add('pin ${entry.title}'),
    onPlaySong: (_, track) => calls.add('play ${track.title}'),
    onTrackOptions: (track) => calls.add('track ${track.title}'),
    onRetry: () => calls.add('retry'),
    onAllowAccess: () => calls.add('allow'),
    onOpenSettings: () => calls.add('settings'),
    onScan: () => calls.add('scan'),
  );

  ImageProvider? noArtwork(_, {bool large = false}) => null;

  setUp(() => calls = []);

  Widget simple({bool failed = false}) => SimpleLibraryView(
    list: LibraryList.albums,
    content: null,
    failed: failed,
    artworkOf: noArtwork,
    actions: actions(),
  );

  Widget studio({bool failed = false}) => StudioLibraryView(
    list: LibraryList.albums,
    content: null,
    failed: failed,
    artworkOf: noArtwork,
    actions: actions(),
  );

  for (final (name, view) in [('Simple', simple), ('Studio', studio)]) {
    testWidgets('$name: while loading, the heading and chips only', (
      tester,
    ) async {
      await pumpControl(tester, view(), theme: OffbeatTheme.dark);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Albums'), findsOneWidget);
      expect(find.byType(OffbeatListRow), findsNothing);
      expect(find.byType(OffbeatEmptyState), findsNothing);

      await tester.tap(find.text('Artists'));
      expect(calls, ['show artists']);
    });

    testWidgets('$name: a failure shows the error block; Try again '
        'retries', (tester) async {
      await pumpControl(tester, view(failed: true), theme: OffbeatTheme.dark);
      expect(find.text('Something went wrong'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(calls, ['retry']);
    });
  }

  group('empty library (S-72, Android): one action per access state', () {
    Widget empty(LibraryAccessStep step, {bool studio = false}) {
      const content = LibraryContent(
        sort: LibrarySort.recent,
        layout: LibraryLayout.list,
        pinned: [],
        items: LibraryPlaylistItems([], likedSongs: 0),
        libraryIsEmpty: true,
      );
      return studio
          ? StudioLibraryView(
              list: LibraryList.playlists,
              content: content,
              failed: false,
              artworkOf: noArtwork,
              actions: actions(),
              emptyStep: step,
            )
          : SimpleLibraryView(
              list: LibraryList.playlists,
              content: content,
              failed: false,
              artworkOf: noArtwork,
              actions: actions(),
              emptyStep: step,
            );
    }

    List<String> pills(WidgetTester tester) => [
      for (final p in tester.widgetList<OffbeatPillButton>(
        find.byType(OffbeatPillButton),
      ))
        p.label,
    ];

    for (final studio in [false, true]) {
      final mode = studio ? 'Studio' : 'Simple';
      testWidgets('$mode: access: "Scan this phone"', (tester) async {
        await pumpControl(
          tester,
          empty(LibraryAccessStep.ready, studio: studio),
          theme: OffbeatTheme.dark,
        );
        expect(find.byType(OffbeatGhostSleeves), findsOneWidget);
        expect(find.text('Nothing here yet'), findsOneWidget);
        expect(
          find.text('Songs you save, or copy onto this phone, show up here.'),
          findsOneWidget,
        );
        expect(pills(tester), ['Scan this phone']);
        expect(find.text('Find something to play'), findsNothing);
        expect(find.text('Pinned'), findsNothing);
        await tester.tap(find.text('Scan this phone'));
        expect(calls, ['scan']);
      });

      testWidgets('$mode: no access: "Allow access"', (tester) async {
        await pumpControl(
          tester,
          empty(LibraryAccessStep.noAccess, studio: studio),
          theme: OffbeatTheme.dark,
        );
        expect(find.text('Nothing here yet'), findsOneWidget);
        expect(
          find.text(
            'Allow Offbeat to read the songs on this phone, and they show '
            'up here.',
          ),
          findsOneWidget,
        );
        expect(pills(tester), ['Allow access']);
        await tester.tap(find.text('Allow access'));
        expect(calls, ['allow']);
      });

      testWidgets('$mode: refused: "Open settings"', (tester) async {
        await pumpControl(
          tester,
          empty(LibraryAccessStep.refused, studio: studio),
          theme: OffbeatTheme.dark,
        );
        expect(find.text('No access to your music'), findsOneWidget);
        expect(pills(tester), ['Open settings']);
        await tester.tap(find.text('Open settings'));
        expect(calls, ['settings']);
      });

      testWidgets('$mode: scanning: the button waits; checking: none', (
        tester,
      ) async {
        await pumpControl(
          tester,
          empty(LibraryAccessStep.scanning, studio: studio),
          theme: OffbeatTheme.dark,
        );
        expect(pills(tester), ['Scanning this phone…']);
        await tester.tap(find.text('Scanning this phone…'));
        expect(calls, isEmpty);

        await pumpControl(
          tester,
          empty(LibraryAccessStep.checking, studio: studio),
          theme: OffbeatTheme.dark,
        );
        expect(find.text('Nothing here yet'), findsOneWidget);
        expect(pills(tester), isEmpty);
      });
    }
  });

  testWidgets('the sort sheet marks the order in text-1, never the accent', (
    tester,
  ) async {
    LibrarySort? picked;
    await pumpControl(
      tester,
      Align(
        alignment: Alignment.bottomCenter,
        child: LibrarySortSheet(
          list: LibraryList.songs,
          sort: LibrarySort.artist,
          onSort: (sort) => picked = sort,
        ),
      ),
      theme: OffbeatTheme.light,
    );
    final check = tester.widget<OffbeatIcon>(
      find.byWidgetPredicate(
        (w) => w is OffbeatIcon && w.icon == OffbeatIcons.check,
      ),
    );
    final c = tokensAt(tester, find.byType(LibrarySortSheet));
    expect(check.color, c.text1);
    await tester.tap(find.text('Date added'));
    expect(picked, LibrarySort.dateAdded);
  });

  // WI-052 error states over a library with songs: access taken away, and
  // album covers not stored (storage full). One banner, with its action.
  group('banner over a library with songs (WI-052)', () {
    Widget withNotice(LibraryNotice? notice, {bool studio = false}) {
      const content = LibraryContent(
        sort: LibrarySort.recent,
        layout: LibraryLayout.list,
        pinned: [],
        items: LibraryPlaylistItems([], likedSongs: 3),
        libraryIsEmpty: false,
      );
      return studio
          ? StudioLibraryView(
              list: LibraryList.playlists,
              content: content,
              failed: false,
              artworkOf: noArtwork,
              actions: actions(),
              notice: notice,
            )
          : SimpleLibraryView(
              list: LibraryList.playlists,
              content: content,
              failed: false,
              artworkOf: noArtwork,
              actions: actions(),
              notice: notice,
            );
    }

    for (final studio in [false, true]) {
      final mode = studio ? 'Studio' : 'Simple';
      for (final (notice, text, action, call) in [
        (
          LibraryNotice.accessLost,
          "Offbeat can't read your music any more",
          'Allow access',
          'allow',
        ),
        (
          LibraryNotice.accessRefused,
          "Offbeat can't read your music any more",
          'Open settings',
          'settings',
        ),
        (
          LibraryNotice.artworkNotSaved,
          'some album covers',
          'Try again',
          'scan',
        ),
      ]) {
        testWidgets('$mode: ${notice.name}: the banner and "$action"', (
          tester,
        ) async {
          await pumpControl(
            tester,
            withNotice(notice, studio: studio),
            theme: OffbeatTheme.light,
          );
          expect(find.byType(OffbeatNoticeBar), findsOneWidget);
          expect(find.textContaining(text), findsOneWidget);
          // The list stays under it.
          expect(find.text('Liked songs'), findsOneWidget);
          final button = find.text(action);
          final target = tester.getSize(
            find.ancestor(of: button, matching: find.byType(OffbeatLinkButton)),
          );
          expect(target.height, greaterThanOrEqualTo(48));
          expect(target.width, greaterThanOrEqualTo(48));
          await tester.tap(button);
          expect(calls, [call]);
        });
      }

      for (final scale in const [1.0, 2.0]) {
        testWidgets('$mode: the banner at 360 × 640, text × $scale: no '
            'overflow, the action at least 48', (tester) async {
          await pumpControl(
            tester,
            withNotice(LibraryNotice.accessLost, studio: studio),
            theme: OffbeatTheme.dark,
            size: const Size(360, 640),
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          final action = tester.getSize(find.byType(OffbeatLinkButton));
          expect(action.height, greaterThanOrEqualTo(48));
        });
      }

      testWidgets('$mode: no notice, no banner', (tester) async {
        await pumpControl(
          tester,
          withNotice(null, studio: studio),
          theme: OffbeatTheme.dark,
        );
        expect(find.byType(OffbeatNoticeBar), findsNothing);
      });
    }
  });
}
