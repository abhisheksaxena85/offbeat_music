// WI-032 session 2: Simple's Search (S-11 `A-S11-Search`), Results (S-12
// `A-S12-Results`) and No results (S-73 `A-S73-NoResults`) in the app, on
// fakes (test/app/startup/fake_startup.dart) with WI-023's seeded library
// and the search samples ("low tide" finds the album "Low Tide Radio", its
// title track and the lyric line "Low tide radio, play it slow"). AC1 for
// Simple: typing shows results, the top result rule, the lyric line,
// clear and recent searches; also No results with "Did you mean", the
// browse tiles (genre results), where taps go, and the layout at 360 × 640
// and 430 × 932 with text × 1 and × 2.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/search/domain/search_results.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_page.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_screen_controller.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../library/data/seeded_library.dart';
import '../../search_samples.dart';
import '../search_app.dart';

void main() {
  late SearchApp s;

  group('S-11 Search', () {
    testWidgets('heading, field, Recent with Clear, Browse tiles from the '
        "library's genres", (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await SearchApp.launch(
        tester,
        AppMode.simple,
        recent: ['low tide', 'juno varela'],
      );

      expect(find.text('Search'), findsWidgets);
      expect(find.text('Songs, artists or a lyric'), findsOneWidget);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
      expect(find.text('low tide'), findsOneWidget);
      expect(find.text('juno varela'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Remove low tide from recent searches'),
        findsOneWidget,
      );
      expect(find.text('Browse'), findsOneWidget);
      expect(
        [
          for (final tile in tester.widgetList<OffbeatBrowseTile>(
            find.byType(OffbeatBrowseTile),
          ))
            tile.label,
        ],
        ['Ambient', 'Indie', 'Jazz', 'Folk'],
      );
      // Recent searches newest first.
      expect(
        tester.getTopLeft(find.text('low tide')).dy,
        lessThan(tester.getTopLeft(find.text('juno varela')).dy),
      );
    });

    testWidgets('no recent searches: no Recent heading', (tester) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      expect(find.text('Recent'), findsNothing);
      expect(find.text('Browse'), findsOneWidget);
    });

    testWidgets('× removes one recent search, Clear removes them all', (
      tester,
    ) async {
      s = await SearchApp.launch(
        tester,
        AppMode.simple,
        recent: ['low tide', 'mira', 'glass'],
      );

      await tester.tap(
        find.bySemanticsLabel('Remove mira from recent searches'),
      );
      await tester.pumpAndSettle();
      expect(find.text('mira'), findsNothing);
      expect(await s.storedRecent(), ['low tide', 'glass']);

      await tester.tap(find.bySemanticsLabel('Clear recent searches'));
      await tester.pumpAndSettle();
      expect(find.text('Recent'), findsNothing);
      expect(await s.storedRecent(), isEmpty);
    });

    testWidgets('the field opens Results ready to type, with the recent '
        'searches', (tester) async {
      s = await SearchApp.launch(tester, AppMode.simple, recent: ['low tide']);

      await tester.tap(find.text('Songs, artists or a lyric'));
      await tester.pumpAndSettle();

      expect(s.location(), s.results);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isTrue);
      expect(field.controller!.text, '');
      expect(find.text('low tide'), findsOneWidget);
      expect(find.bySemanticsLabel('Back to search'), findsOneWidget);
      expect(find.bySemanticsLabel('Clear search'), findsNothing);
    });

    testWidgets('a recent search opens its results and moves to the top', (
      tester,
    ) async {
      s = await SearchApp.launch(
        tester,
        AppMode.simple,
        recent: ['mira', 'low tide'],
      );

      await tester.tap(find.text('low tide'));
      await tester.pumpAndSettle();

      expect(s.router.state.uri.path, s.results);
      expect(s.router.state.uri.queryParameters, {'q': 'low tide'});
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'low tide',
      );
      expect(find.text('Top result'), findsOneWidget);
      expect(await s.storedRecent(), ['low tide', 'mira']);
    });

    testWidgets("a browse tile shows its genre's songs, albums and artists", (
      tester,
    ) async {
      s = await SearchApp.launch(tester, AppMode.simple);

      await tester.tap(find.text('Jazz'));
      await tester.pumpAndSettle();

      expect(s.location(), '${s.results}?genre=Jazz');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Jazz',
      );
      expect(find.text('Top result'), findsNothing);
      expect(find.text('Songs'), findsOneWidget);
      final found = s.state.view as SearchFound;
      expect(found.genre, 'Jazz');
      expect(found.results.songs, hasLength(50));
      expect({for (final t in found.results.songs) t.genre}, {'Jazz'});
      expect(found.results.albums, hasLength(6));
      expect(found.results.artists, isNotEmpty);
      expect(find.text(found.results.songs.first.title), findsOneWidget);
      expect(await s.storedRecent(), isEmpty, reason: 'not typed');
    });
  });

  group('S-12 Results', () {
    testWidgets('typing shows results after the debounce: top result, '
        'songs, the lyric line', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await SearchApp.launch(tester, AppMode.simple);

      await tester.tap(find.text('Songs, artists or a lyric'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'low tide');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Top result'), findsNothing, reason: 'still waiting');
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Top result'), findsOneWidget);
      final card = tester.widget<OffbeatTopResultCard>(
        find.byType(OffbeatTopResultCard),
      );
      expect(card.title, 'Low Tide Radio');
      expect(card.subtitle, 'Album by Mira Solanke');
      expect(find.bySemanticsLabel('Play Low Tide Radio'), findsOneWidget);
      expect(find.text('Songs'), findsOneWidget);
      expect(find.bySemanticsLabel('Clear search'), findsOneWidget);

      await s.scrollTo(find.text('In the lyrics'));
      final lyric = find.byWidgetPredicate(
        (w) =>
            w is OffbeatListRow && w.subtitle == 'Low tide radio, play it slow',
      );
      await s.scrollTo(lyric);
      final row = tester.widget<OffbeatListRow>(lyric);
      expect(row.title, seedTrack(5, 3).title);
      expect(row.subtitleHighlights, const [TextRange(start: 0, end: 8)]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('top result rule: an exact song beats an album that starts '
        'with it; an artist wins on the name', (tester) async {
      s = await SearchApp.launch(tester, AppMode.simple);

      await s.type('glass');
      var card = tester.widget<OffbeatTopResultCard>(
        find.byType(OffbeatTopResultCard),
      );
      expect(card.title, exactSong);
      expect(card.subtitle, startsWith('Song by '));

      await s.type('mira solanke');
      card = tester.widget<OffbeatTopResultCard>(
        find.byType(OffbeatTopResultCard),
      );
      expect(card.title, 'Mira Solanke');
      expect(card.subtitle, 'Artist');
      expect(card.round, isTrue);
    });

    testWidgets('clear empties the field and shows the recent searches; '
        'back returns to Search', (tester) async {
      s = await SearchApp.launch(tester, AppMode.simple, recent: ['mira']);
      await s.type('low tide');
      expect(find.text('Top result'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Clear search'));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, '');
      expect(field.focusNode!.hasFocus, isTrue);
      expect(find.text('Top result'), findsNothing);
      expect(find.text('mira'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back to search'));
      await tester.pumpAndSettle();
      expect(s.location(), s.search);
    });

    testWidgets('submitting records the search; typing alone does not', (
      tester,
    ) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('low tide');
      expect(await s.storedRecent(), isEmpty);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(await s.storedRecent(), ['low tide']);

      await tester.tap(find.bySemanticsLabel('Back to search'));
      await tester.pumpAndSettle();
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('low tide'), findsOneWidget);
    });

    testWidgets('the top result opens its album below Search and records '
        'the search', (tester) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('low tide');

      await tester.tap(find.text('Album by Mira Solanke'));
      await tester.pumpAndSettle();

      expect(
        s.location(),
        Uri.decodeComponent(
          ShellScreens.album.locationUnder(s.search, {
            'albumId': seedAlbumId(0).value,
          }),
        ),
      );
      expect(await s.storedRecent(), ['low tide']);
    });

    testWidgets("the play button plays the album's tracks in order", (
      tester,
    ) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('low tide');

      await tester.tap(find.bySemanticsLabel('Play Low Tide Radio'));
      await s.settlePlayback();

      expect(s.app.handler.queue.value, hasLength(10));
      expect(s.app.handler.queue.value.first.id, seedTrackId(0, 0).value);
      expect(s.app.handler.playbackState.value.playing, isTrue);
      expect(
        s.app.handler.queueSource,
        AlbumPlaySource(seedAlbumId(0)),
        reason: 'WI-055: started from the album',
      );
      expect(s.location(), s.results, reason: 'playing stays on Results');
      await s.stopPlayback();
    });

    testWidgets('WI-055: an artist top result plays from the artist; a song '
        'row then starts a queue from other', (tester) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('mira solanke');

      await tester.tap(find.bySemanticsLabel('Play Mira Solanke'));
      await s.settlePlayback();
      expect(
        s.app.handler.queueSource,
        ArtistPlaySource(seedTrack(0, 0).artistId),
      );
      await s.stopPlayback();

      await s.scrollTo(find.text('Songs'));
      await tester.tap(
        find
            .descendant(
              of: find.byType(SearchResultsPage),
              matching: find.byType(OffbeatListRow),
            )
            .at(1),
      );
      await s.settlePlayback();
      expect(s.app.handler.queueSource, PlaySource.other);
      await s.stopPlayback();
    });

    testWidgets('WI-035: a playlist top result plays the playlist from the '
        'start, as the playlist; an empty one has no play button', (
      tester,
    ) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('monday gently');
      expect(s.state.view, isA<SearchFound>());
      expect((s.state.view as SearchFound).results.top, isA<PlaylistHit>());

      await tester.tap(find.bySemanticsLabel('Play Monday, gently'));
      await s.settlePlayback();
      expect(
        [for (final item in s.app.handler.queue.value) item.id],
        [for (var n = 0; n < 4; n++) seedTrackId(0, n).value],
      );
      expect(s.app.handler.playbackState.value.queueIndex, 0);
      expect(s.app.handler.queueSource, const PlaylistPlaySource(1));
      await s.stopPlayback();

      await s.type('rain on the window');
      expect((s.state.view as SearchFound).results.top, isA<PlaylistHit>());
      expect(find.bySemanticsLabel('Play rain on the window'), findsNothing);
    });

    testWidgets('a song row plays the songs from it; "more" opens Track '
        'options', (tester) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('mira solanke');
      await s.scrollTo(find.text('Songs'));

      final rows = find.descendant(
        of: find.byType(SearchResultsPage),
        matching: find.byType(OffbeatListRow),
      );
      final second = tester.widget<OffbeatListRow>(rows.at(1));
      await tester.tap(rows.at(1));
      await s.settlePlayback();
      expect(s.app.handler.playbackState.value.queueIndex, 1);
      expect(s.app.handler.mediaItem.value?.title, second.title);
      await s.stopPlayback();

      await tester.tap(
        find.bySemanticsLabel('More options for ${second.title}').first,
      );
      await tester.pumpAndSettle();
      expect(s.location(), startsWith('${s.search}/track/'));
    });
  });

  group('S-73 No results', () {
    testWidgets('what was searched, "Did you mean" and the tips; the '
        'suggestion shows its results', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('lwo tdie raido');

      expect(find.text('No matches for “lwo tdie raido”'), findsOneWidget);
      expect(find.text('Did you mean'), findsOneWidget);
      final chip = find.widgetWithText(OffbeatChip, 'low tide radio');
      expect(chip, findsOneWidget);
      expect(find.text('Check the spelling'), findsOneWidget);
      expect(find.text('Try a line from the song'), findsOneWidget);
      expect(find.text('Search by artist or album'), findsOneWidget);

      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'low tide radio',
      );
      expect(
        tester
            .widget<OffbeatTopResultCard>(find.byType(OffbeatTopResultCard))
            .title,
        'Low Tide Radio',
      );
    });

    testWidgets('nothing close: no "Did you mean", the tips stay', (
      tester,
    ) async {
      s = await SearchApp.launch(tester, AppMode.simple);
      await s.type('zzzz qqqq');

      expect(find.text('No matches for “zzzz qqqq”'), findsOneWidget);
      expect(find.text('Did you mean'), findsNothing);
      expect(find.text('Check the spelling'), findsOneWidget);
    });
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(430, 932)]) {
      for (final scale in const [1.0, 2.0]) {
        final at =
            '${size.width.toInt()} × ${size.height.toInt()}, text × '
            '$scale';
        testWidgets('$at: Search, Results and No results lay out without '
            'overflow', (tester) async {
          setScreen(tester, size, scale);
          s = await SearchApp.launch(
            tester,
            AppMode.simple,
            recent: ['low tide', 'songs for rain'],
          );
          expect(tester.takeException(), isNull, reason: 'S-11');

          await s.type('low tide');
          await s.scrollTo(find.text('In the lyrics'));
          expect(tester.takeException(), isNull, reason: 'S-12');

          await s.type('lwo tdie raido');
          expect(tester.takeException(), isNull, reason: 'S-73');
          expect(find.text('Search by artist or album'), findsOneWidget);
        });
      }
    }
  });
}
