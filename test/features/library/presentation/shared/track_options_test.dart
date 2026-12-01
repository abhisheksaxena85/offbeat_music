// WI-038 session 1: Track options (S-34, `A-S34-TrackOptions` /
// `B-S34-TrackOptions`), opened as `…/track/<id>` on the seeded library
// (song 5/0, not liked, in no playlist): the sheet's parts in each mode
// (Studio adds Track info and Edit tags; Download hidden, ADR-008), every
// option (like, add to playlist, share, play next, add to queue, go to
// album, go to artist, sleep timer, track info, edit tags, close), from a
// tab and from Now Playing; at two phone sizes and two text sizes.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/control_colors.dart';
import 'package:offbeat_music/design/icons/offbeat_icon.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/presentation/shared/add_to_playlist.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/artist_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_options.dart';
import 'package:offbeat_music/features/playlists/data/drift_like_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

final _track = seedTrackId(5, 0);
final _seed = seedTrack(5, 0);

String _options(String base) =>
    ShellScreens.trackOptions.locationUnder(base, {'trackId': _track.value});

/// [location] as `LibraryApp.location` reads it (decoded).
String _decoded(String location) => Uri.decodeComponent(location);

/// The sheet for song 5/0 below the Library tab (or below [base]).
Future<LibraryApp> _open(
  WidgetTester tester, {
  AppMode mode = AppMode.simple,
  String Function(LibraryApp s)? base,
}) async {
  final s = await LibraryApp.launch(tester, mode);
  s.router.go(_options(base?.call(s) ?? s.library));
  await s.settleData();
  expect(find.byType(TrackOptionsSheet), findsOneWidget);
  return s;
}

Finder _item(String label) => find.widgetWithText(LibrarySheetItem, label);
Finder _tile(String label) => find.widgetWithText(TrackOptionsTile, label);

/// What the system share sheet was asked to share.
List<Object?> _shares(WidgetTester tester) {
  final shared = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/share'),
    (call) async {
      shared.add((call.arguments as Map)['text']);
      return 'dev.fluttercommunity.plus/share/unavailable';
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      null,
    ),
  );
  return shared;
}

Future<bool> _liked(LibraryApp s) async => (await s.tester.runAsync(
  () => DriftLikeRepository(s.db).watchIsLiked(_track).first,
))!;

void main() {
  testWidgets("Simple: the song, Like / Add to playlist / Share, then Play "
      'next, Add to queue, Go to album, Go to artist, Sleep timer; no '
      'Studio items, no Download', (tester) async {
    setScreen(tester, const Size(390, 844), 1);
    await _open(tester);

    expect(find.text(_seed.title), findsOneWidget);
    expect(find.text(_seed.artist), findsWidgets);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    // 76 px tall (taller when a label wraps: the test font is wider than
    // Bricolage), all three alike.
    final heights = {
      for (final label in ['Like', 'Add to playlist', 'Share'])
        tester.getSize(_tile(label)).height,
    };
    expect(heights, hasLength(1));
    expect(heights.single, greaterThanOrEqualTo(76));
    final items = [
      for (final item in tester.widgetList<LibrarySheetItem>(
        find.byType(LibrarySheetItem),
      ))
        item.label,
    ];
    expect(items, [
      'Play next',
      'Add to queue',
      'Go to album',
      'Go to artist',
      'Sleep timer',
    ]);
    expect(tester.getSize(_item('Play next')).height, 52);
    expect(find.text('Download'), findsNothing);
  });

  testWidgets('Studio adds Track info and Edit tags (Download hidden, '
      'ADR-008); they open S-54 and S-53 above the sheet', (tester) async {
    final s = await _open(tester, mode: AppMode.studio);

    expect(_item('Track info'), findsOneWidget);
    expect(_item('Edit tags'), findsOneWidget);
    expect(find.text('Download'), findsNothing);

    await tester.ensureVisible(_item('Track info'));
    await tester.tap(_item('Track info'));
    await s.settleData();
    expect(
      s.location(),
      _decoded(ShellScreens.trackInfo.locationUnder(_options(s.library))),
    );
    s.router.pop();
    await s.settleData();

    await tester.ensureVisible(_item('Edit tags'));
    await tester.tap(_item('Edit tags'));
    await s.settleData();
    expect(
      s.location(),
      _decoded(ShellScreens.tagEditor.locationUnder(_options(s.library))),
    );
  });

  testWidgets('Like likes the song: "Liked", the heart filled in the accent '
      '(§2.2); a second tap unlikes it', (tester) async {
    final s = await _open(tester);
    expect(await _liked(s), isFalse);

    await tester.tap(_tile('Like'));
    await s.settleData();
    expect(await _liked(s), isTrue);
    expect(_tile('Liked'), findsOneWidget);
    final heart = tester.widget<OffbeatIcon>(
      find.descendant(
        of: _tile('Liked'),
        matching: find.byWidgetPredicate(
          (w) => w is OffbeatIcon && w.icon == OffbeatIcons.heart,
        ),
      ),
    );
    expect(heart.filled, isTrue);
    expect(
      heart.color,
      ControlColors.of(tester.element(_tile('Liked'))).accent,
    );

    await tester.tap(_tile('Liked'));
    await s.settleData();
    expect(await _liked(s), isFalse);
    expect(_tile('Like'), findsOneWidget);
  });

  for (final mode in AppMode.values) {
    testWidgets('${mode.name}: Add to playlist opens S-35 above the sheet '
        '(WI-035)', (tester) async {
      final s = await _open(tester, mode: mode);
      await tester.tap(_tile('Add to playlist'));
      await s.settleData();
      expect(
        s.location(),
        _decoded(ShellScreens.addToPlaylist.locationUnder(_options(s.library))),
      );
      expect(find.byType(AddToPlaylistSheet), findsOneWidget);
    });
  }

  testWidgets('Share hands "Title — Artist" to the system share sheet', (
    tester,
  ) async {
    final shared = _shares(tester);
    final s = await _open(tester);

    await tester.tap(_tile('Share'));
    await s.settleData();
    expect(shared, ['${_seed.title} — ${_seed.artist}']);
  });

  testWidgets('Play next and Add to queue put the song in the queue and '
      'close the sheet', (tester) async {
    final s = await _open(tester);

    await tester.tap(_item('Play next'));
    await s.settleData();
    await s.settlePlayback();
    expect(find.byType(TrackOptionsSheet), findsNothing);
    expect(s.location(), s.library);
    expect([for (final i in s.app.handler.queue.value) i.id], [_track.value]);

    s.router.go(
      ShellScreens.trackOptions.locationUnder(s.library, {
        'trackId': seedTrackId(6, 1).value,
      }),
    );
    await s.settleData();
    await tester.tap(_item('Add to queue'));
    await s.settleData();
    await s.settlePlayback();
    expect(
      [for (final i in s.app.handler.queue.value) i.id],
      [_track.value, seedTrackId(6, 1).value],
    );

    s.router.go(
      ShellScreens.trackOptions.locationUnder(s.library, {
        'trackId': seedTrackId(7, 2).value,
      }),
    );
    await s.settleData();
    await tester.tap(_item('Play next'));
    await s.settleData();
    await s.settlePlayback();
    expect(
      [for (final i in s.app.handler.queue.value) i.id],
      [_track.value, seedTrackId(7, 2).value, seedTrackId(6, 1).value],
    );
    await s.stopPlayback();
  });

  testWidgets('Go to album / Go to artist open the song\'s album and artist '
      'below the tab, in place of the sheet', (tester) async {
    final s = await _open(tester);

    await tester.tap(_item('Go to album'));
    await s.settleData();
    expect(
      s.location(),
      _decoded(
        ShellScreens.album.locationUnder(s.library, {
          'albumId': seedAlbumId(5).value,
        }),
      ),
    );
    expect(find.byType(AlbumPage), findsOneWidget);
    expect(find.byType(TrackOptionsSheet), findsNothing);

    s.router.go(_options(s.library));
    await s.settleData();
    await tester.tap(_item('Go to artist'));
    await s.settleData();
    expect(
      s.location(),
      _decoded(
        ShellScreens.artist.locationUnder(s.library, {
          'artistId': _seed.artistId.value,
        }),
      ),
    );
    expect(find.byType(ArtistPage), findsOneWidget);
  });

  testWidgets('Sleep timer takes the sheet\'s place; Close goes back', (
    tester,
  ) async {
    final s = await _open(tester);

    await tester.tap(_item('Sleep timer'));
    await s.settleData();
    expect(s.location(), ShellScreens.sleepTimer.locationUnder(s.library));
    expect(find.byType(TrackOptionsSheet), findsNothing);

    s.router.go(_options(s.library));
    await s.settleData();
    await tester.tap(find.bySemanticsLabel('Close'));
    await s.settleData();
    expect(s.location(), s.library);
    expect(find.byType(TrackOptionsSheet), findsNothing);
  });

  testWidgets('from Now Playing: the album closes the player (as its own '
      'links do), the sleep timer opens over the player', (tester) async {
    final s = await _open(
      tester,
      base: (s) => ShellScreens.nowPlaying.locationUnder(s.library),
    );
    final player = ShellScreens.nowPlaying.locationUnder(s.library);

    await tester.tap(_item('Sleep timer'));
    await s.settleData();
    expect(
      s.location(),
      _decoded(ShellScreens.sleepTimer.locationUnder(player)),
    );

    s.router.go(_options(player));
    await s.settleData();
    await tester.tap(_item('Go to album'));
    await s.settleData();
    expect(
      s.location(),
      _decoded(
        ShellScreens.album.locationUnder(s.library, {
          'albumId': seedAlbumId(5).value,
        }),
      ),
    );
  });

  testWidgets('a song that is gone says so', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.simple);
    s.router.go(
      ShellScreens.trackOptions.locationUnder(s.library, {
        'trackId': MediaId.mediaStore(999999).value,
      }),
    );
    await s.settleData();
    expect(
      find.text('This song is not in your library any more'),
      findsOneWidget,
    );
    expect(_item('Play next'), findsNothing);
  });

  for (final mode in AppMode.values) {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets('${mode.name} lays out at $size, text ×$scale', (
          tester,
        ) async {
          setScreen(tester, size, scale);
          await _open(tester, mode: mode);
          expect(tester.takeException(), isNull);
          final last = mode == AppMode.studio ? 'Edit tags' : 'Sleep timer';
          await tester.ensureVisible(_item(last));
          await tester.pumpAndSettle();
          expect(_item(last).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
