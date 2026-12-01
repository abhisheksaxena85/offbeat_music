// WI-035 session 2: Simple's New playlist and rename (S-63,
// `A-S63-NewPlaylist`): the name sheet over the Library (title, the name
// field focused, Cancel / Create off while blank), Create opens the new
// playlist; the playlist's "More options" → Rename saves a new name; the
// `new-playlist` route shows the same sheet; the sheet at two phone sizes
// and two text sizes.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor.dart';
import 'package:offbeat_music/features/library/presentation/shared/playlist_editor_page.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_playlist_view.dart';
import 'package:offbeat_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../library_app.dart';

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

Future<void> _openSheet(LibraryApp s) async {
  await s.tester.tap(find.bySemanticsLabel('New playlist'));
  await s.tester.pumpAndSettle();
  expect(find.byType(PlaylistNameSheet), findsOneWidget);
}

void main() {
  testWidgets('New playlist: the name sheet; Create is off while the name '
      'is blank; Create makes the playlist and opens it', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    final s = await LibraryApp.launch(tester, AppMode.simple);
    await _openSheet(s);

    expect(find.text('New playlist'), findsWidgets);
    expect(find.text('Playlist name'), findsOneWidget);
    expect(_pill('Cancel'), findsOneWidget);
    expect(tester.widget<OffbeatPillButton>(_pill('Create')).onPressed, isNull);
    // Focused, so the keyboard comes up at once.
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);

    await tester.enterText(find.byType(EditableText), '   ');
    await tester.pump();
    expect(tester.widget<OffbeatPillButton>(_pill('Create')).onPressed, isNull);

    await tester.enterText(find.byType(EditableText), ' Sunday cooking ');
    await tester.pump();
    await tester.tap(_pill('Create'));
    await s.settleData();

    final made = (await tester.runAsync(
      () => DriftPlaylistRepository(s.db).all(),
    ))!.where((p) => p.name == 'Sunday cooking').single;
    expect(s.location(), playlistLocation(s.library, made.id));
    expect(find.byType(SimplePlaylistView), findsOneWidget);
    expect(find.text('Sunday cooking'), findsOneWidget);
    expect(find.text('No songs yet'), findsOneWidget);
  });

  testWidgets('Cancel closes the sheet and makes nothing', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.simple);
    final before = (await tester.runAsync(
      () => DriftPlaylistRepository(s.db).all(),
    ))!.length;
    await _openSheet(s);
    await tester.enterText(find.byType(EditableText), 'Not this one');
    await tester.tap(_pill('Cancel'));
    await s.settleData();
    expect(find.byType(PlaylistNameSheet), findsNothing);
    expect(
      (await tester.runAsync(() => DriftPlaylistRepository(s.db).all()))!,
      hasLength(before),
    );
  });

  testWidgets('More options → Rename: the sheet with the name; Save renames', (
    tester,
  ) async {
    final s = await LibraryApp.launch(tester, AppMode.simple);
    s.router.go(
      ShellScreens.playlist.locationUnder(s.library, {'playlistId': '1'}),
    );
    await s.settleData();

    await tester.tap(find.bySemanticsLabel('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    expect(find.text('Rename playlist'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'Monday, gently',
    );
    await tester.enterText(find.byType(EditableText), 'Tuesday, slowly');
    await tester.tap(_pill('Save'));
    await s.settleData();

    expect(find.byType(PlaylistNameSheet), findsNothing);
    expect(find.text('Tuesday, slowly'), findsOneWidget);
    expect(
      (await tester.runAsync(() => DriftPlaylistRepository(s.db).byId(1)))
          ?.name,
      'Tuesday, slowly',
    );
  });

  testWidgets('Liked songs has no "More options"', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.simple);
    s.router.go(
      ShellScreens.playlist.locationUnder(s.library, {
        'playlistId': ShellScreens.likedSongsId,
      }),
    );
    await s.settleData();
    expect(find.bySemanticsLabel('More options'), findsNothing);
  });

  testWidgets('the new-playlist route (e.g. from Studio\'s editor) shows the '
      'name sheet; Create opens the playlist in its place', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.simple);
    unawaited(s.router.push(ShellScreens.newPlaylist.locationUnder(s.library)));
    await s.settleData();
    expect(find.byType(PlaylistEditorPage), findsOneWidget);
    expect(find.byType(PlaylistNameSheet), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'Drive home');
    await tester.pump();
    await tester.tap(_pill('Create'));
    await s.settleData();
    await tester.pumpAndSettle();
    expect(find.byType(SimplePlaylistView), findsOneWidget);
    expect(find.text('Drive home'), findsOneWidget);
    expect(find.byType(PlaylistEditorPage), findsNothing);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('the sheet at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale: no overflow', (tester) async {
        setScreen(tester, size, scale);
        final s = await LibraryApp.launch(tester, AppMode.simple);
        await _openSheet(s);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
