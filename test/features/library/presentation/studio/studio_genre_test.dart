// WI-045 session 2: Studio's Genre and mood (S-23, `B-S23-Genre`) in the
// app on the seeded library (genres Indie, Jazz, Ambient, Folk): opened
// from Studio Search's browse tiles and from Studio Home's mood chips
// (`genre/mood:<mood>`, WI-031's table), the chips, a popular song playing,
// cards opening the album and the artist, a gone genre, a mood with no
// genres, long card titles kept whole (BUG-001), and the layout at two
// phone sizes and two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/app_routes.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/components/controls/chips.dart';
import 'package:offbeat_music/design/components/music/browse_tile.dart';
import 'package:offbeat_music/design/components/music/card.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/home/presentation/shared/home_moods.dart';
import 'package:offbeat_music/features/library/domain/album.dart';
import 'package:offbeat_music/features/library/presentation/shared/genre_controller.dart';
import 'package:offbeat_music/features/library/presentation/shared/genre_page.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_genre_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../../../design/components/controls/harness.dart';
import '../../data/seeded_library.dart';
import '../genre_screenshots_test.dart' show unwindSample;
import '../screenshot_support.dart' show loadScreenshotFonts;
import '../library_app.dart';

const String _search = '/x/search';

Future<LibraryApp> _openGenre(WidgetTester tester, String genreId) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.router.go(ShellScreens.genre.locationUnder(_search, {'genre': genreId}));
  await s.settleData();
  expect(find.byType(GenrePage), findsOneWidget);
  return s;
}

Finder _scroll() => find.descendant(
  of: find.byType(StudioGenreView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: _scroll());
  await tester.pumpAndSettle();
}

List<String> _cardTitles(WidgetTester tester, {bool round = false}) => [
  for (final card in tester.widgetList<OffbeatCard>(find.byType(OffbeatCard)))
    if (card.round == round) card.title,
];

Finder _chip(String label) => find.widgetWithText(OffbeatChip, label);

void main() {
  testWidgets('Studio Search\'s browse tile opens the genre: title, counts, '
      'chips, New albums, Popular songs; no editorial playlists', (
    tester,
  ) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(_search);
    await s.settleData();
    await tester.tap(find.widgetWithText(OffbeatBrowseTile, 'Jazz'));
    await s.settleData();

    expect(
      s.location(),
      ShellScreens.genre.locationUnder(_search, {'genre': 'Jazz'}),
    );
    expect(find.byType(StudioGenreView), findsOneWidget);
    expect(find.text('Jazz'), findsOneWidget);
    expect(find.text('6 artists, 60 songs in your library'), findsOneWidget);
    for (final label in ['New', 'Popular', 'Artists']) {
      expect(_chip(label), findsOneWidget);
    }
    // ADR-008: no editorial playlists.
    expect(find.text('Playlists'), findsNothing);
    expect(find.text('New albums'), findsOneWidget);
    // Jazz is album k % 4 == 1; the newest added first.
    expect(_cardTitles(tester).first, seedAlbums[21]);
    expect(
      tester.widget<OffbeatCard>(find.byType(OffbeatCard).first).size,
      132,
    );

    await _scrollTo(tester, find.text('Popular songs'));
    await _scrollTo(tester, find.byType(OffbeatTrackRow).last);
    final rows = find.byType(OffbeatTrackRow);
    expect(rows, findsNWidgets(genrePopularLimit));
    expect(tester.getSize(rows.first).height, 52);
    expect(
      tester.widget<OffbeatTrackRow>(rows.first).trailing,
      OffbeatTrackTrailing.both,
    );
  });

  testWidgets('Studio Home\'s mood chip opens the mood: its genres together', (
    tester,
  ) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(AppRoutes.home(AppMode.studio));
    await s.settleData();
    await tester.tap(_chip('Unwind'));
    await s.settleData();

    expect(
      s.location(),
      Uri.decodeComponent(
        ShellScreens.genre.locationUnder(AppRoutes.home(AppMode.studio), {
          'genre': 'mood:unwind',
        }),
      ),
    );
    expect(find.text('Unwind'), findsOneWidget);
    expect(find.text('Slow songs for the end of the day.'), findsOneWidget);
    // Unwind = Jazz and Folk on this library (WI-031's table): Folk's album
    // 23 is the newest, then Jazz's 21.
    expect(_cardTitles(tester).take(2), [seedAlbums[23], seedAlbums[21]]);
    final content = s.container
        .read(genreControllerProvider('mood:unwind'))
        .value!;
    expect(content.genres.names, ['Folk', 'Jazz']);
    expect(content.songCount, 110);
  });

  testWidgets('the chips: one list alone, more of it; again shows all', (
    tester,
  ) async {
    await _openGenre(tester, 'Indie');

    await tester.tap(_chip('Popular'));
    await tester.pumpAndSettle();
    expect(find.text('New albums'), findsNothing);
    expect(find.text('Popular songs'), findsOneWidget);
    await _scrollTo(tester, find.byType(OffbeatTrackRow).last);
    expect(
      tester.widgetList<OffbeatTrackRow>(find.byType(OffbeatTrackRow)).length,
      greaterThan(genrePopularLimit),
    );

    await tester.scrollUntilVisible(
      _chip('Artists'),
      -300,
      scrollable: _scroll(),
    );
    await tester.tap(_chip('Artists'));
    await tester.pumpAndSettle();
    expect(find.text('Popular songs'), findsNothing);
    expect(find.text('Artists'), findsNWidgets(2)); // the chip and heading
    final artists = _cardTitles(tester, round: true);
    expect(artists, isNotEmpty);
    expect(_cardTitles(tester), isEmpty);

    await tester.tap(_chip('Artists'));
    await tester.pumpAndSettle();
    expect(find.text('New albums'), findsOneWidget);
    expect(find.text('Popular songs'), findsOneWidget);
  });

  testWidgets('a popular song plays the popular songs from it; cards open '
      'the album and the artist below the tab', (tester) async {
    final s = await _openGenre(tester, 'Indie');

    final row = find.byType(OffbeatTrackRow).first;
    await _scrollTo(tester, row);
    await tester.tap(row);
    await s.settlePlayback();
    expect(s.app.handler.queue.value, hasLength(genrePopularMore));
    expect(s.app.handler.queueSource, PlaySource.other);
    await s.stopPlayback();

    await tester.scrollUntilVisible(
      find.byType(OffbeatCard).first,
      -300,
      scrollable: _scroll(),
    );
    await tester.tap(find.byType(OffbeatCard).first);
    await s.settleData();
    expect(
      s.location(),
      Uri.decodeComponent(
        ShellScreens.album.locationUnder(_search, {
          'albumId': seedAlbumId(20).value,
        }),
      ),
    );
  });

  testWidgets('an artist card (Artists chip) opens the artist below the tab', (
    tester,
  ) async {
    final s = await _openGenre(tester, 'Indie');
    await tester.tap(_chip('Artists'));
    await tester.pumpAndSettle();
    final first = find.byWidgetPredicate((w) => w is OffbeatCard && w.round);
    await tester.tap(first.first);
    await s.settleData();
    expect(s.location(), startsWith('$_search/artist/'));
  });

  testWidgets('a genre no song has any more reads as gone', (tester) async {
    await _openGenre(tester, 'Polka');
    expect(find.text('This genre is gone'), findsOneWidget);
    expect(_chip('New'), findsNothing);
  });

  testWidgets('a mood none of the genres fit shows its empty block', (
    tester,
  ) async {
    await _openGenre(tester, 'mood:energy');
    expect(find.text('Energy'), findsOneWidget);
    expect(find.text('Nothing for this mood yet'), findsOneWidget);
    expect(_chip('New'), findsNothing);
  });

  testWidgets('an unknown mood reads as gone', (tester) async {
    await _openGenre(tester, 'mood:sleepy');
    expect(find.text('This genre is gone'), findsOneWidget);
  });

  test('the route\'s genre: a tag, a mood, or nothing', () {
    expect(genreSubjectOf('Jazz'), const GenreTagSubject('Jazz'));
    expect(
      genreSubjectOf(ShellScreens.moodGenreId('focus')),
      const GenreMoodSubject(HomeMood.focus),
    );
    expect(genreSubjectOf('mood:nope'), isNull);
    expect(genreSubjectOf('  '), isNull);
  });

  test('the genre\'s glow: the palette\'s in dark, its accent at the light '
      'glow\'s alpha in light; the accent stays', () {
    final palette = AccentPalette.fallback.copyWith(
      glow: const Color(0xFF1A2227),
      accentDark: const Color(0xFFBEE9D7),
    );
    final dark = themeWithGenreGlow(OffbeatTheme.dark, palette);
    expect(dark.extension<OffbeatColors>()!.glow, const Color(0xFF1A2227));
    expect(
      dark.extension<OffbeatColors>()!.accentFill,
      OffbeatTheme.dark.extension<OffbeatColors>()!.accentFill,
    );
    final light = themeWithGenreGlow(OffbeatTheme.light, palette);
    expect(
      light.extension<OffbeatColors>()!.glow,
      const Color(0xFFBEE9D7).withValues(alpha: OffbeatColors.light.glow.a),
    );
  });

  testWidgets('a long album title is kept whole on its card (BUG-001)', (
    tester,
  ) async {
    // The real font: the test font's wider letters would not fit at all.
    await loadScreenshotFonts();
    final sample = unwindSample();
    final long = sample.albums.first;
    final content = GenreContent(
      subject: sample.subject,
      genres: sample.genres,
      songCount: sample.songCount,
      albums: [
        Album(
          id: long.id,
          title: 'Rain on the window',
          artist: long.artist,
          artistId: long.artistId,
          trackCount: long.trackCount,
        ),
        ...sample.albums.skip(1),
      ],
      popular: sample.popular,
      artists: sample.artists,
    );
    await pumpControl(
      tester,
      StudioGenreView(
        genre: AsyncData(content),
        artworkOf: (_, {large = false}) => null,
        actions: GenreActions(
          onBack: () {},
          onPlayPopular: (_) {},
          onTrackOptions: (_) {},
          onOpenAlbum: (_) {},
          onOpenArtist: (_) {},
          onRetry: () {},
        ),
      ),
      theme: OffbeatTheme.dark,
      size: const Size(390, 844),
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('Rain on the window'),
    );
    expect(paragraph.didExceedMaxLines, isFalse);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale', (tester) async {
        setScreen(tester, size, scale);
        await _openGenre(tester, 'mood:unwind');
        expect(tester.takeException(), isNull);
        await _scrollTo(tester, find.text('Popular songs'));
        await _scrollTo(tester, find.byType(OffbeatTrackRow).last);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          _chip('Artists'),
          -300,
          scrollable: _scroll(),
        );
        await tester.tap(_chip('Artists'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
