// WI-032 session 3: Studio's Search (S-11 `B-S11-Search`), Results (S-12
// `B-S12-Results`) and No results (S-73 `B-S73-NoResults`) in the app, on
// fakes with WI-023's seeded library and the search samples (`search_app.dart`).
// AC1 for Studio: typing shows results, the top result rule, the filter
// chips, the lyric line, clear and recent searches; also the voice button
// left out (ADR-008), tiles opening the genre (S-23), song lengths, Studio's
// row density, and the layout at 360 × 640 and 430 × 932 with text × 1 and
// × 2.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/components/music/music.dart';
import 'package:offbeat_music/features/search/presentation/shared/search_screen_controller.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../library/data/seeded_library.dart';
import '../../search_samples.dart';
import '../search_app.dart';

void main() {
  late SearchApp s;

  Finder chip(String label) => find.widgetWithText(OffbeatChip, label);
  bool selected(WidgetTester tester, String label) =>
      tester.widget<OffbeatChip>(chip(label)).selected!;

  group('S-11 Search', () {
    testWidgets('heading in display-m, the field without a voice button, '
        'Recent and the browse tiles', (tester) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await SearchApp.launch(tester, AppMode.studio, recent: ['low tide']);

      final heading = tester.widget<Text>(
        find
            .descendant(
              of: find.byType(Semantics),
              matching: find.text('Search'),
            )
            .first,
      );
      expect(heading.style!.fontSize, 26, reason: 'display-m');
      expect(find.text('Songs, artists or a lyric'), findsOneWidget);
      expect(find.bySemanticsLabel('Search by voice'), findsNothing);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('low tide'), findsOneWidget);
      expect(
        [
          for (final tile in tester.widgetList<OffbeatBrowseTile>(
            find.byType(OffbeatBrowseTile),
          ))
            tile.label,
        ],
        ['Ambient', 'Indie', 'Jazz', 'Folk'],
      );
    });

    testWidgets('a browse tile opens the genre (S-23)', (tester) async {
      s = await SearchApp.launch(tester, AppMode.studio);

      await tester.tap(find.text('Jazz'));
      await tester.pumpAndSettle();
      expect(s.location(), '${s.search}/genre/Jazz');
    });

    testWidgets('the field opens Results ready to type; a recent search '
        'opens its results', (tester) async {
      s = await SearchApp.launch(tester, AppMode.studio, recent: ['low tide']);

      await tester.tap(find.text('Songs, artists or a lyric'));
      await tester.pumpAndSettle();
      expect(s.location(), s.results);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isTrue,
      );

      await tester.tap(find.text('low tide'));
      await tester.pumpAndSettle();
      expect(s.fieldText, 'low tide');
      expect(find.text('Top result'), findsOneWidget);
      expect(await s.storedRecent(), ['low tide']);
    });
  });

  group('S-12 Results', () {
    testWidgets('typing shows the chips (All selected), the top result, '
        'songs with their lengths in Studio rows, the lyric line', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 844), 1);
      s = await SearchApp.launch(tester, AppMode.studio);
      await s.type('low tide');

      for (final label in const [
        'All',
        'Songs',
        'Albums',
        'Artists',
        'Playlists',
        'Lyrics',
      ]) {
        expect(chip(label), findsOneWidget, reason: label);
        expect(selected(tester, label), label == 'All', reason: label);
      }
      final card = tester.widget<OffbeatTopResultCard>(
        find.byType(OffbeatTopResultCard),
      );
      expect(card.title, 'Low Tide Radio');
      expect(card.subtitle, 'Album by Mira Solanke');

      final songs = (s.state.view as SearchFound).results.songs;
      final first = find.widgetWithText(OffbeatTrackRow, songs.first.title);
      await s.scrollTo(first);
      final row = tester.widget<OffbeatTrackRow>(first);
      expect(row.trailing, OffbeatTrackTrailing.both);
      expect(row.density, OffbeatRowDensity.studio);
      expect(
        find.descendant(
          of: first,
          matching: find.text(formatTrackTime(songs.first.duration)),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(first).height, 52);

      final lyric = find.byWidgetPredicate(
        (w) =>
            w is OffbeatListRow && w.subtitle == 'Low tide radio, play it slow',
      );
      await s.scrollTo(lyric);
      final lyricRow = tester.widget<OffbeatListRow>(lyric);
      expect(lyricRow.title, seedTrack(5, 3).title);
      expect(lyricRow.density, OffbeatRowDensity.studio);
      expect(lyricRow.subtitleHighlights, const [TextRange(start: 0, end: 8)]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chips filter: Albums shows the albums with the top result '
        'first, Lyrics only the lyric matches, All everything again', (
      tester,
    ) async {
      s = await SearchApp.launch(tester, AppMode.studio);
      await s.type('low tide');

      await tester.tap(chip('Albums'));
      await tester.pumpAndSettle();
      expect(selected(tester, 'Albums'), isTrue);
      expect(selected(tester, 'All'), isFalse);
      expect(find.byType(OffbeatTopResultCard), findsNothing);
      expect(find.text('Albums'), findsNWidgets(2), reason: 'chip, heading');
      expect(find.text('Songs'), findsOneWidget, reason: 'the chip only');
      expect(find.text('In the lyrics'), findsNothing);
      expect(
        tester
            .widgetList<OffbeatListRow>(find.byType(OffbeatListRow))
            .first
            .title,
        'Low Tide Radio',
      );

      await tester.tap(chip('Lyrics'));
      await tester.pumpAndSettle();
      expect(find.text('In the lyrics'), findsOneWidget);
      expect(find.byType(OffbeatTrackRow), findsNothing);

      await tester.tap(chip('All'));
      await tester.pumpAndSettle();
      expect(find.byType(OffbeatTopResultCard), findsOneWidget);
    });

    testWidgets('the chip stays while typing; clear resets it', (tester) async {
      s = await SearchApp.launch(tester, AppMode.studio);
      await s.type('low tide');
      await tester.tap(chip('Songs'));
      await tester.pumpAndSettle();

      await s.type('mira solanke');
      expect(selected(tester, 'Songs'), isTrue);
      expect(find.byType(OffbeatTopResultCard), findsNothing);
      expect(find.byType(OffbeatTrackRow), findsWidgets);

      await tester.tap(find.bySemanticsLabel('Clear search'));
      await tester.pumpAndSettle();
      expect(s.state.filter, SearchFilter.all);
    });

    testWidgets('top result rule: an exact song beats an album that starts '
        'with it; an artist wins on the name', (tester) async {
      s = await SearchApp.launch(tester, AppMode.studio);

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
      expect(
        (card.title, card.subtitle, card.round),
        ('Mira Solanke', 'Artist', true),
      );
    });

    testWidgets('clear shows the recent searches; submit records; back '
        'returns to Search', (tester) async {
      s = await SearchApp.launch(tester, AppMode.studio, recent: ['mira']);
      await s.type('low tide');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(await s.storedRecent(), ['low tide', 'mira']);

      await tester.tap(find.bySemanticsLabel('Clear search'));
      await tester.pumpAndSettle();
      expect(s.fieldText, '');
      expect(find.text('mira'), findsOneWidget);
      expect(chip('All'), findsNothing, reason: 'chips only with results');

      await tester.tap(find.bySemanticsLabel('Back to search'));
      await tester.pumpAndSettle();
      expect(s.location(), s.search);
    });

    testWidgets('a song row plays the songs from it', (tester) async {
      s = await SearchApp.launch(tester, AppMode.studio);
      await s.type('mira solanke');
      final songs = (s.state.view as SearchFound).results.songs;
      final second = find.widgetWithText(OffbeatTrackRow, songs[1].title);
      await s.scrollTo(second);

      await tester.tap(second);
      await s.settlePlayback();
      expect(s.app.handler.playbackState.value.queueIndex, 1);
      expect(s.app.handler.mediaItem.value?.title, songs[1].title);
      await s.stopPlayback();
    });
  });

  group('S-73 No results', () {
    testWidgets('what was searched, "Did you mean", the tips; no chips', (
      tester,
    ) async {
      s = await SearchApp.launch(tester, AppMode.studio);
      await s.type('lwo tdie raido');

      expect(find.text('No matches for “lwo tdie raido”'), findsOneWidget);
      expect(chip('low tide radio'), findsOneWidget);
      expect(chip('All'), findsNothing);
      expect(find.text('Search by artist or album'), findsOneWidget);

      await tester.tap(chip('low tide radio'));
      await tester.pumpAndSettle();
      expect(s.fieldText, 'low tide radio');
      expect(find.byType(OffbeatTopResultCard), findsOneWidget);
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
            AppMode.studio,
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
