// WI-034 session 1: Simple's Album (S-20, `A-S20-Album`) in the app, on
// the seeded library (album 0 "Low Tide Radio" by Mira Solanke, 2010, ten
// fictional tracks of 2:31–2:40): the artboard's copy, Play / Shuffle /
// track tap start the album with the album as the queue's source (WI-055),
// the current track, the artist link and back, a gone album, and the
// layout at two phone sizes and two text sizes.
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/eq_bars.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/design/components/music/record_sleeve.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_parts.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_album_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

/// The Album of [album] below the Library tab.
Future<LibraryApp> _openAlbum(WidgetTester tester, {MediaId? album}) async {
  final s = await LibraryApp.launch(tester, AppMode.simple);
  s.router.go(_albumAt(s, album ?? seedAlbumId(0)));
  await s.settleData();
  expect(find.byType(SimpleAlbumView), findsOneWidget);
  return s;
}

String _albumAt(LibraryApp s, MediaId album) =>
    ShellScreens.album.locationUnder(s.library, {'albumId': album.value});

/// Track n of album 0 as the tracklist shows it.
String _title(int n) => seedTrack(0, n).title;

Finder _row(int n) => find.widgetWithText(OffbeatTrackRow, _title(n));

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

Finder _scroll() => find.descendant(
  of: find.byType(SimpleAlbumView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

/// Scrolls the Album until [finder] shows.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: _scroll());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the artboard\'s parts with the album\'s data: cover, title, '
      'artist, year, songs and length, Play, Shuffle, numbered tracks with '
      'their lengths', (tester) async {
    final semantics = tester.ensureSemantics();
    await _openAlbum(tester);

    expect(find.byType(OffbeatRecordSleeve), findsOneWidget);
    expect(find.bySemanticsLabel('Album cover: Low Tide Radio'), findsOne);
    expect(find.text('Low Tide Radio'), findsOneWidget);
    expect(find.widgetWithText(AlbumArtistLink, 'Mira Solanke'), findsOne);
    // 151 … 160 s = 25 min 55 s.
    expect(find.text('2010, 10 songs, 26 min'), findsOneWidget);
    expect(_pill('Play'), findsOneWidget);
    expect(_pill('Shuffle'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOne);

    final first = tester.widget<OffbeatTrackRow>(_row(0));
    expect(first.lead, OffbeatTrackLead.number);
    expect(first.index, 1);
    expect(first.trailing, OffbeatTrackTrailing.duration);
    expect(first.current, isFalse);
    expect(find.descendant(of: _row(0), matching: find.text('2:31')), findsOne);
    // 52 px rows, as the artboard's `h: 52`.
    expect(tester.getSize(_row(0)).height, 52);
    await _scrollTo(tester, _row(9));
    expect(tester.widget<OffbeatTrackRow>(_row(9)).index, 10);
    expect(find.descendant(of: _row(9), matching: find.text('2:40')), findsOne);
    semantics.dispose();
  });

  testWidgets('Play: the album from its first track, in order, as the '
      'album; the playing track is marked', (tester) async {
    final s = await _openAlbum(tester);
    await s.app.handler.setShuffleMode(AudioServiceShuffleMode.all);

    await tester.tap(_pill('Play'));
    await s.settlePlayback();

    final handler = s.app.handler;
    expect(handler.queueSource, AlbumPlaySource(seedAlbumId(0)));
    expect(
      [for (final item in handler.queue.value) item.id],
      [for (var n = 0; n < 10; n++) seedTrackId(0, n).value],
    );
    expect(handler.playbackState.value.queueIndex, 0);
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.none,
    );
    expect(handler.playbackState.value.playing, isTrue);

    await tester.pump();
    expect(tester.widget<OffbeatTrackRow>(_row(0)).current, isTrue);
    expect(tester.widget<OffbeatTrackRow>(_row(1)).current, isFalse);
    expect(
      find.descendant(of: _row(0), matching: find.byType(OffbeatEqBars)),
      findsOneWidget,
    );
    await s.stopPlayback();
  });

  testWidgets('Shuffle: the album shuffled, from a random track, as the '
      'album', (tester) async {
    final s = await _openAlbum(tester);

    await tester.tap(_pill('Shuffle'));
    await s.settlePlayback();

    final handler = s.app.handler;
    expect(handler.queueSource, AlbumPlaySource(seedAlbumId(0)));
    expect(handler.queue.value, hasLength(10));
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.all,
    );
    expect(handler.playbackState.value.playing, isTrue);
    await s.stopPlayback();
  });

  testWidgets('a track: the album from that track, as the album', (
    tester,
  ) async {
    final s = await _openAlbum(tester);

    await _scrollTo(tester, _row(3));
    await tester.tap(_row(3));
    await s.settlePlayback();

    final handler = s.app.handler;
    expect(handler.queueSource, AlbumPlaySource(seedAlbumId(0)));
    expect(handler.queue.value, hasLength(10));
    expect(handler.playbackState.value.queueIndex, 3);
    expect(handler.mediaItem.value?.title, _title(3));
    await tester.pump();
    expect(tester.widget<OffbeatTrackRow>(_row(3)).current, isTrue);
    await s.stopPlayback();
  });

  testWidgets('the artist link opens the album\'s artist below the same tab; '
      'back returns to the Library', (tester) async {
    final s = await _openAlbum(tester);

    await tester.tap(find.widgetWithText(AlbumArtistLink, 'Mira Solanke'));
    await s.settleData();
    expect(
      s.location(),
      ShellScreens.artist
          .locationUnder(s.library, {'artistId': seedArtistId(1).value})
          .replaceAll('%3A', ':'),
    );

    s.router.pop();
    await s.settleData();
    expect(find.byType(SimpleAlbumView), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await s.settleData();
    expect(s.location(), s.library);
  });

  testWidgets('an album that is not in the library says so; no buttons', (
    tester,
  ) async {
    await _openAlbum(tester, album: MediaId.mediaStore(99999));
    expect(find.text('This album isn\'t here any more'), findsOneWidget);
    expect(find.text('Its songs are no longer on this phone.'), findsOne);
    expect(_pill('Play'), findsNothing);
    // A route id that is no media id reads the same.
    final page = tester.widget<AlbumPage>(find.byType(AlbumPage));
    expect(page.base, '/s/library');
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final textScale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $textScale', (tester) async {
        setScreen(tester, size, textScale);
        final s = await _openAlbum(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Low Tide Radio'), findsOneWidget);
        await tester.scrollUntilVisible(_row(9), 200, scrollable: _scroll());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Play and Shuffle keep a 48 px target at any size.
        await tester.scrollUntilVisible(
          _pill('Play'),
          -200,
          scrollable: _scroll(),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(_pill('Play')).height, greaterThanOrEqualTo(48));
        expect(
          tester
              .getSize(find.widgetWithText(AlbumArtistLink, 'Mira Solanke'))
              .height,
          greaterThanOrEqualTo(48),
        );
        expect(s.location(), contains('/album/'));
      });
    }
  }
}
