// WI-046 session 2: Studio's tag editor (S-53, `B-S53-TagEditor`) in the
// app, on the seeded library (song 0/0 "… No. 1" by Mira Solanke on "Low
// Tide Radio", track 1, 2010): the ways in (Track options' "Edit tags",
// Track info's tag button), the fields filled with the song's values, Save
// off until something changes, a saved edit shown in Track info, the
// Library and on the playing song (Now Playing, the notification), an album
// edit that moves the song (ADR-010), Year / Track errors, "Reset to file
// tags", Close, a song that is gone, a picked photo, and the layout at two
// phone sizes and two text sizes.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/core/database/app_database.dart';
import 'package:offbeat_music/core/database/database_provider.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/artwork.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/data/source/artwork_cache.dart';
import 'package:offbeat_music/features/library/data/tag_edits.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor.dart';
import 'package:offbeat_music/features/library/presentation/shared/tag_editor_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_info_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_options.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_tag_editor_view.dart';
import 'package:offbeat_music/features/player/data/drift_saved_queue_repository.dart';
import 'package:offbeat_music/features/player/data/offbeat_audio_handler.dart';
import 'package:offbeat_music/features/player/data/queue_controls.dart';
import 'package:offbeat_music/features/player/data/queue_providers.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../../player/support/fake_audio_focus.dart';
import '../../../player/support/fake_playback_engine.dart';
import '../../../player/support/fake_source_availability.dart';
import '../../data/seeded_library.dart';
import '../library_app.dart';

final _id = seedTrackId(0, 0);
final _seed = seedTrack(0, 0);

String _options(LibraryApp s, [MediaId? id]) => ShellScreens.trackOptions
    .locationUnder(s.library, {'trackId': (id ?? _id).value});

String _tags(LibraryApp s, [MediaId? id]) =>
    ShellScreens.tagEditor.locationUnder(_options(s, id));

/// The tag editor of song 0/0, opened from its Track options below the
/// Library tab.
Future<LibraryApp> _openEditor(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.router.go(_options(s));
  await s.settleData();
  final item = find.widgetWithText(LibrarySheetItem, 'Edit tags');
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await s.settleData();
  expect(find.byType(TagEditorPage), findsOneWidget);
  return s;
}

/// The text fields, in order: Title, Artist, Album, Year, Track.
Finder _fields() => find.descendant(
  of: find.byType(StudioTagEditorView),
  matching: find.byType(TextField),
);

String _text(WidgetTester tester, int field) =>
    tester.widget<TextField>(_fields().at(field)).controller!.text;

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<OffbeatPillButton>(_pill(label)).onPressed != null;

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find
        .descendant(
          of: find.byType(StudioTagEditorView),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// Taps Save and lets the database work finish.
Future<void> _save(WidgetTester tester, LibraryApp s) async {
  await tester.tap(_pill('Save'));
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await s.settleData();
  }
}

void _setScreen(WidgetTester tester, Size size, double textScale) {
  tester.view
    ..physicalSize = size * 3
    ..devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  testWidgets('Track options\' "Edit tags" opens the editor above the sheet '
      "with the song's values; Save is off until something changes", (
    tester,
  ) async {
    final s = await _openEditor(tester);
    expect(s.location(), Uri.decodeComponent(_tags(s)));

    expect(find.text('Edit tags'), findsOneWidget);
    expect(find.bySemanticsLabel('Close without saving'), findsOneWidget);
    expect(
      tester.getSize(find.byType(OffbeatArtwork)),
      const Size.square(StudioTagEditorView.artworkSize),
    );
    expect(find.text('Change artwork'), findsOneWidget);
    expect(find.text('Taken from the album'), findsOneWidget);
    for (final label in ['Title', 'Artist', 'Album', 'Year', 'Track']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // Disc and Genre are drawn but are not tag edits (ADR-005).
    expect(find.text('Disc'), findsNothing);
    expect(find.text('Genre'), findsNothing);
    expect(_text(tester, 0), _seed.title);
    expect(_text(tester, 1), 'Mira Solanke');
    expect(_text(tester, 2), 'Low Tide Radio');
    expect(_text(tester, 3), '2010');
    expect(_text(tester, 4), '1');
    await _scrollTo(tester, find.text(_seed.fileName!));
    // Nothing to reset: the song reads as its file.
    expect(_pill('Reset to file tags'), findsNothing);
    expect(_enabled(tester, 'Save'), isFalse);

    await tester.enterText(_fields().at(0), 'Chai at Midnight');
    await tester.pump();
    expect(_enabled(tester, 'Save'), isTrue);
    await tester.enterText(_fields().at(0), _seed.title);
    await tester.pump();
    expect(_enabled(tester, 'Save'), isFalse);
  });

  testWidgets('Save stores the edit, closes the editor and shows the new '
      'title in Track options, Track info, the Library and on the playing '
      'song (Now Playing, the media notification)', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    final song = await tester.runAsync(
      () => DriftTrackRepository(s.db).byId(_id),
    );
    unawaited(s.container.read(queueControlsProvider).playTracks([song!]));
    await s.settlePlayback();
    await s.stopPlayback();
    expect(s.app.handler.mediaItem.value!.title, _seed.title);

    s.router.go(_tags(s));
    await s.settleData();
    await tester.enterText(_fields().at(0), '  Chai at Midnight ');
    await tester.enterText(_fields().at(1), 'Kavya Meridian');
    await tester.pump();
    await _save(tester, s);

    expect(find.byType(TagEditorPage), findsNothing);
    expect(s.location(), Uri.decodeComponent(_options(s)));
    expect(find.byType(TrackOptionsSheet), findsOneWidget);
    expect(find.text('Chai at Midnight'), findsWidgets);

    final item = s.app.handler.mediaItem.value!;
    expect(item.id, _id.value);
    expect(item.title, 'Chai at Midnight');
    expect(item.artist, 'Kavya Meridian');
    expect(s.app.handler.queue.value.single.title, 'Chai at Midnight');

    final stored = (await tester.runAsync(
      () => DriftTrackRepository(s.db).overrideFor(_id),
    ))!;
    expect(stored.title, 'Chai at Midnight');
    expect(stored.artist, 'Kavya Meridian');
    expect(stored.album, isNull);

    s.router.go(ShellScreens.trackInfo.locationUnder(_options(s)));
    await s.settleData();
    expect(find.byType(TrackInfoPage), findsOneWidget);
    expect(find.text('Chai at Midnight'), findsOneWidget);
    expect(find.text('Kavya Meridian, Low Tide Radio'), findsOneWidget);
  });

  testWidgets('an album and artist edit moves the song into that album '
      '(ADR-010)', (tester) async {
    final s = await _openEditor(tester);
    await tester.enterText(_fields().at(2), seedAlbums[1]);
    await tester.pump();
    await _save(tester, s);

    final read = (await tester.runAsync(
      () => DriftTrackRepository(s.db).byId(_id),
    ))!;
    expect(read.album, seedAlbums[1]);
    expect(read.albumId, seedAlbumId(1));
    final albums = (await tester.runAsync(
      () => s.db.select(s.db.albums).get(),
    ))!;
    expect(
      albums.firstWhere((a) => a.id == seedAlbumId(1).value).trackCount,
      11,
    );
    expect(
      albums.firstWhere((a) => a.id == seedAlbumId(0).value).trackCount,
      9,
    );
  });

  testWidgets('Year and Track take whole numbers: an error under the field '
      'and Save off; an emptied field goes back to the file tag', (
    tester,
  ) async {
    final s = await _openEditor(tester);

    await tester.enterText(_fields().at(3), '20x5');
    await tester.enterText(_fields().at(4), '0');
    await tester.pump();
    expect(find.text('Use a year like 2025'), findsOneWidget);
    expect(find.text('Use a number from 1 to 999'), findsOneWidget);
    expect(_enabled(tester, 'Save'), isFalse);

    await tester.enterText(_fields().at(3), '2026');
    await tester.enterText(_fields().at(4), '');
    await tester.pump();
    expect(find.text('Use a year like 2025'), findsNothing);
    expect(find.text('Use a number from 1 to 999'), findsNothing);
    expect(tester.widget<TextField>(_fields().at(4)).decoration!.hintText, '1');
    expect(_enabled(tester, 'Save'), isTrue);
    await _save(tester, s);

    final stored = (await tester.runAsync(
      () => DriftTrackRepository(s.db).overrideFor(_id),
    ))!;
    expect(stored.year, 2026);
    expect(stored.trackNumber, isNull);
  });

  testWidgets('"Reset to file tags" puts the file\'s tags back in the '
      'fields; Save then removes the edits', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    await tester.runAsync(
      () => DriftTrackRepository(s.db).saveOverride(
        TagOverride(
          trackId: _id,
          title: 'Edited before',
          year: 1999,
          updatedAt: DateTime.utc(2026, 12, 1),
        ),
      ),
    );
    s.router.go(_tags(s));
    await s.settleData();
    expect(_text(tester, 0), 'Edited before');
    expect(_text(tester, 3), '1999');

    await _scrollTo(tester, _pill('Reset to file tags'));
    await tester.tap(_pill('Reset to file tags'));
    await tester.pumpAndSettle();
    expect(_text(tester, 0), _seed.title);
    expect(_text(tester, 3), '2010');
    expect(_pill('Reset to file tags'), findsNothing);
    expect(_enabled(tester, 'Save'), isTrue);

    await _save(tester, s);
    expect(
      await tester.runAsync(() => DriftTrackRepository(s.db).overrideFor(_id)),
      isNull,
    );
  });

  testWidgets('Close leaves without saving; Track info\'s tag button opens '
      'the same editor', (tester) async {
    final s = await _openEditor(tester);
    await tester.enterText(_fields().at(0), 'Never saved');
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Close without saving'));
    await s.settleData();
    expect(find.byType(TrackOptionsSheet), findsOneWidget);
    expect(
      await tester.runAsync(() => DriftTrackRepository(s.db).overrideFor(_id)),
      isNull,
    );

    s.router.go(ShellScreens.trackInfo.locationUnder(_options(s)));
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('Edit tags'));
    await s.settleData();
    expect(find.byType(TagEditorPage), findsOneWidget);
    expect(_text(tester, 0), _seed.title);
  });

  testWidgets('a song that is gone shows why, with no Save', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(_tags(s, MediaId.mediaStore(999999)));
    await s.settleData();

    expect(
      find.text("This song isn't in your library any more"),
      findsOneWidget,
    );
    expect(_pill('Save'), findsNothing);
    expect(_fields(), findsNothing);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('the editor at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale: no overflow, every target '
          'at least 48', (tester) async {
        _setScreen(tester, size, scale);
        final s = await _openEditor(tester);
        await tester.enterText(_fields().at(3), 'abc');
        await tester.pump();
        expect(tester.takeException(), isNull);
        final close = find.byWidgetPredicate(
          (w) =>
              w is OffbeatIconButton &&
              w.semanticLabel == 'Close without saving',
        );
        expect(tester.getSize(close).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(close).height, greaterThanOrEqualTo(48));
        await _scrollTo(tester, find.text(_seed.fileName!));
        expect(tester.takeException(), isNull);
        expect(s.location(), Uri.decodeComponent(_tags(s)));
      });
    }
  }

  group('artwork', () {
    late AppDatabase db;
    late Directory root;
    late OffbeatAudioHandler handler;

    setUp(() async {
      db = await openSeededLibrary(closeStreamsSynchronously: true);
      root = await Directory.systemTemp.createTemp('tag_editor_artwork');
      handler = OffbeatAudioHandler(
        FakePlaybackEngine(),
        FakeSourceAvailability(),
        focus: FakeAudioFocus(),
        preferences: FakeInterruptionPreferences(),
      );
    });

    tearDown(() async {
      await handler.dispose();
      await db.close();
      await root.delete(recursive: true);
    });

    testWidgets('"Change artwork" picks a photo; Save copies it into the '
        "app as the song's artwork", (tester) async {
      final picture = File('${root.path}/picked.jpg')
        ..writeAsBytesSync([0xFF, 0xD8, 0xFF]);
      var picks = 0;
      final router = GoRouter(
        initialLocation: '/edit',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Text('below'),
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) => TagEditorPage(trackId: _id.value),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      final queue = QueueControls(
        handler: handler,
        trackById: DriftTrackRepository(db).byId,
        albumArtwork: (_) async => null,
        savedQueues: DriftSavedQueueRepository(db),
        unknownArtist: 'Unknown artist',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            albumArtworkImagesProvider.overrideWithValue(null),
            artworkCacheProvider.overrideWith(
              (ref) async => ArtworkCache(Directory('${root.path}/artwork')),
            ),
            playlistCoverPickerProvider.overrideWithValue(() async {
              picks++;
              return picture.path;
            }),
            trackArtworkStoreProvider.overrideWithValue(
              PlaylistCoverStore(
                () async => root,
                folder: TagEdits.artworkFolderName,
              ),
            ),
            queueControlsProvider.overrideWithValue(queue),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: OffbeatTheme.dark,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pumpAndSettle();
      }

      expect(_enabled(tester, 'Save'), isFalse);
      await tester.tap(_pill('Change artwork'));
      await tester.pumpAndSettle();
      expect(picks, 1);
      expect(find.text('Chosen for this song'), findsOneWidget);
      expect(
        tester.widget<OffbeatArtwork>(find.byType(OffbeatArtwork)).image,
        FileImage(picture),
      );
      expect(_enabled(tester, 'Save'), isTrue);

      await tester.tap(_pill('Save'));
      // Each file step of the save needs real time.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pumpAndSettle();
      }

      expect(find.text('below'), findsOneWidget);
      final chosen = (await tester.runAsync(
        () => DriftTrackRepository(db).byId(_id),
      ))!.artworkPath!;
      expect(chosen, startsWith('${root.path}/${TagEdits.artworkFolderName}/'));
      expect(File(chosen).readAsBytesSync(), [0xFF, 0xD8, 0xFF]);
    });
  });
}
