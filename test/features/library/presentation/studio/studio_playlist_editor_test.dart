// WI-035 session 2: Studio's New / Edit playlist (S-63,
// `B-S63-NewPlaylist`): the Library's New playlist opens the editor (close,
// "New playlist", Create off while the name is blank; the cover with
// "Change cover" and "Made from your songs"; Name, Description; no
// collaborative or download switches, ADR-008); Create makes the playlist
// and opens it; "Close without saving" makes nothing; the playlist's "More
// options" → Edit playlist saves changes; a picked cover is kept (a small
// router of its own, with a fake picker and a temporary cover folder); the
// editor at two phone sizes and two text sizes.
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
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/features/library/data/library_providers.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_parts.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_playlist_editor_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_playlist_view.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/playlists/data/like_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

/// The editor's Name and Description fields, in that order.
Finder _fields() => find.byType(EditableText);

Future<LibraryApp> _openNew(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  await tester.tap(find.bySemanticsLabel('New playlist'));
  await s.settleData();
  expect(find.byType(StudioPlaylistEditorView), findsOneWidget);
  return s;
}

void main() {
  testWidgets("the artboard's parts; Create is off while the name is "
      'blank; Create makes the playlist and opens it', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await _openNew(tester);

    expect(s.location(), '${s.library}/new-playlist');
    expect(find.bySemanticsLabel('Close without saving'), findsOneWidget);
    expect(find.text('New playlist'), findsWidgets);
    expect(find.text('Change cover'), findsOneWidget);
    expect(find.text('Made from your songs'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Let friends add songs'), findsNothing);
    expect(find.text('Download to this phone'), findsNothing);
    // 44 drawn (`h: 44`) in a 48 px target.
    expect(
      tester.widget<OffbeatPillButton>(_pill('Create')).size,
      OffbeatPillSize.small,
    );
    expect(tester.widget<OffbeatPillButton>(_pill('Create')).onPressed, isNull);
    expect(
      tester.widget<PlaylistCover>(find.byType(PlaylistCover)).size,
      StudioPlaylistEditorView.coverSize,
    );

    await tester.enterText(_fields().at(0), 'Sunday cooking');
    await tester.enterText(_fields().at(1), 'Loud enough to hear over the pan');
    await tester.pump();
    await tester.tap(_pill('Create'));
    await s.settleData();
    await tester.pumpAndSettle();

    final made = (await tester.runAsync(
      () => DriftPlaylistRepository(s.db).all(),
    ))!.where((p) => p.name == 'Sunday cooking').single;
    expect(made.description, 'Loud enough to hear over the pan');
    expect(s.location(), playlistLocation(s.library, made.id));
    expect(find.byType(StudioPlaylistView), findsOneWidget);
    expect(find.text('Loud enough to hear over the pan'), findsOneWidget);
  });

  testWidgets('"Close without saving" goes back and makes nothing', (
    tester,
  ) async {
    final s = await _openNew(tester);
    await tester.enterText(_fields().at(0), 'Not this one');
    await tester.tap(find.bySemanticsLabel('Close without saving'));
    await s.settleData();
    expect(s.location(), s.library);
    final names = (await tester.runAsync(
      () => DriftPlaylistRepository(s.db).all(),
    ))!.map((p) => p.name);
    expect(names, isNot(contains('Not this one')));
  });

  testWidgets('More options → Edit playlist: the editor with the name; Save '
      'stores the changes and goes back', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(
      ShellScreens.playlist.locationUnder(s.library, {'playlistId': '1'}),
    );
    await s.settleData();

    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit playlist'));
    await s.settleData();

    expect(find.byType(StudioPlaylistEditorView), findsOneWidget);
    expect(find.text('Edit playlist'), findsOneWidget);
    expect(_pill('Save'), findsOneWidget);
    expect(
      tester.widget<EditableText>(_fields().at(0)).controller.text,
      'Monday, gently',
    );
    // Its songs' sleeve stands for the cover.
    expect(find.text('Made from your songs'), findsOneWidget);

    await tester.enterText(_fields().at(0), 'Monday, softly');
    await tester.enterText(_fields().at(1), 'For the first coffee');
    await tester.tap(_pill('Save'));
    await s.settleData();
    await tester.pumpAndSettle();

    expect(find.byType(StudioPlaylistView), findsOneWidget);
    expect(find.text('Monday, softly'), findsOneWidget);
    expect(find.text('For the first coffee'), findsOneWidget);
    final stored = await tester.runAsync(
      () => DriftPlaylistRepository(s.db).byId(1),
    );
    expect(stored?.description, 'For the first coffee');
  });

  group('Change cover (a router of its own)', () {
    late AppDatabase db;
    late Directory root;

    setUp(() async {
      db = await openSeededLibrary(closeStreamsSynchronously: true);
      root = Directory.systemTemp.createTempSync('offbeat_editor');
    });

    tearDown(() async {
      await db.close();
      root.deleteSync(recursive: true);
    });

    testWidgets('a picked picture shows as the cover and is kept with the '
        'new playlist', (tester) async {
      final picture = File('${root.path}/picked.jpg')
        ..writeAsBytesSync([0xFF, 0xD8, 0xFF]);
      var picks = 0;
      final router = GoRouter(
        initialLocation: '/x/library/new-playlist',
        routes: [
          GoRoute(
            path: '/x/library',
            builder: (context, state) => const SizedBox(),
            routes: [
              GoRoute(
                path: 'new-playlist',
                builder: (context, state) => const PlaylistEditorPage(
                  mode: AppMode.studio,
                  base: '/x/library',
                ),
              ),
              GoRoute(
                path: 'playlist/:playlistId',
                builder: (context, state) =>
                    Text('opened ${state.pathParameters['playlistId']}'),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            albumArtworkImagesProvider.overrideWithValue(null),
            playlistCoverPickerProvider.overrideWithValue(() async {
              picks++;
              return picture.path;
            }),
            playlistCoverStoreProvider.overrideWithValue(
              PlaylistCoverStore(() async => root),
            ),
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
      await tester.pumpAndSettle();

      await tester.tap(_pill('Change cover'));
      await tester.pumpAndSettle();
      expect(picks, 1);
      expect(find.text('Made from your songs'), findsNothing);
      expect(
        tester.widget<PlaylistCover>(find.byType(PlaylistCover)).image,
        FileImage(picture),
      );

      await tester.enterText(_fields().at(0), 'Rain on the window');
      await tester.pump();
      await tester.tap(_pill('Create'));
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pumpAndSettle();
      }

      final made = (await tester.runAsync(
        () => DriftPlaylistRepository(db).all(),
      ))!.where((p) => p.name == 'Rain on the window').single;
      expect(find.text('opened ${made.id}'), findsOneWidget);
      expect(
        made.coverPath,
        startsWith('${root.path}/${PlaylistCoverStore.folderName}/'),
      );
      expect(File(made.coverPath!).readAsBytesSync(), [0xFF, 0xD8, 0xFF]);
    });
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('the editor at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale: no overflow', (tester) async {
        setScreen(tester, size, scale);
        await _openNew(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
