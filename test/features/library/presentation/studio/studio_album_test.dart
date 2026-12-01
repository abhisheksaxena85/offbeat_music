// WI-034 session 2: Studio's Album (S-20, `B-S20-Album`) in the app, on
// the seeded library (album 0 "Low Tide Radio" by Mira Solanke, 2010, ten
// fictional FLAC tracks): the artboard's copy with the quality badge, 48 px
// rows with lengths and "more", Play / Shuffle / track tap with the album
// as the queue's source (WI-055), the Studio additions (Track options,
// Credits and details → Track info), the artist link, and the layout at
// two phone sizes and two text sizes.
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/badge.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/design/components/music/record_sleeve.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/presentation/shared/album_parts.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_album_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

Future<LibraryApp> _openAlbum(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.router.go(
    ShellScreens.album.locationUnder(s.library, {
      'albumId': seedAlbumId(0).value,
    }),
  );
  await s.settleData();
  expect(find.byType(StudioAlbumView), findsOneWidget);
  return s;
}

String _title(int n) => seedTrack(0, n).title;

Finder _row(int n) => find.widgetWithText(OffbeatTrackRow, _title(n));

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

Finder _scroll() => find.descendant(
  of: find.byType(StudioAlbumView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: _scroll());
  await tester.pumpAndSettle();
}

/// [location] as the router shows it (`:` not encoded).
String _plain(String location) => Uri.decodeComponent(location);

void main() {
  testWidgets('the artboard\'s parts: 168 px sleeve, title, artist line '
      'with the quality badge, 48 px Play and Shuffle, 48 px rows with '
      'length and more, Credits and details', (tester) async {
    await _openAlbum(tester);

    final sleeve = tester.widget<OffbeatRecordSleeve>(
      find.byType(OffbeatRecordSleeve),
    );
    expect(sleeve.sleeveSize, 168);
    expect(sleeve.recordSize, 152);
    expect(find.text('Low Tide Radio'), findsOneWidget);
    expect(find.widgetWithText(AlbumArtistLink, 'Mira Solanke'), findsOne);
    expect(find.text('2010, 10 songs, 26 min'), findsOneWidget);
    // The seeded files are FLAC without a bit depth: the format alone.
    expect(find.widgetWithText(OffbeatBadge, 'FLAC'), findsOneWidget);
    expect(tester.getSize(_pill('Play')).height, 48);
    expect(tester.getSize(_pill('Shuffle')).height, 48);

    final first = tester.widget<OffbeatTrackRow>(_row(0));
    expect(first.trailing, OffbeatTrackTrailing.both);
    expect(first.index, 1);
    expect(tester.getSize(_row(0)).height, 48);
    expect(
      find.descendant(of: _row(0), matching: find.byType(OffbeatIconButton)),
      findsOneWidget,
    );
    await _scrollTo(tester, find.byType(AlbumCreditsLink));
    expect(find.text('Credits and details'), findsOneWidget);
    // No download button (ADR-008).
    expect(find.bySemanticsLabel('Download album'), findsNothing);
  });

  testWidgets('Play, Shuffle and a track start the album as the album', (
    tester,
  ) async {
    final s = await _openAlbum(tester);
    final handler = s.app.handler;
    final source = AlbumPlaySource(seedAlbumId(0));

    // Scrolling settles only before playback starts (the bars move).
    await _scrollTo(tester, _row(5));
    await tester.tap(find.text(_title(5)));
    await s.settlePlayback();
    expect(handler.queueSource, source);
    expect(handler.playbackState.value.queueIndex, 5);
    await tester.pump();
    expect(tester.widget<OffbeatTrackRow>(_row(5)).current, isTrue);

    await tester.scrollUntilVisible(
      _pill('Shuffle'),
      -200,
      scrollable: _scroll(),
    );
    await tester.pump();
    await tester.tap(_pill('Shuffle'));
    await s.settlePlayback();
    expect(handler.queueSource, source);
    expect(handler.queue.value, hasLength(10));
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.all,
    );

    await tester.tap(_pill('Play'));
    await s.settlePlayback();
    expect(handler.queueSource, source);
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.none,
    );
    expect(handler.playbackState.value.queueIndex, 0);
    await s.stopPlayback();
  });

  testWidgets('a row\'s more button opens Track options for that track; '
      'Credits and details opens Track info for the first track', (
    tester,
  ) async {
    final s = await _openAlbum(tester);
    final options = ShellScreens.trackOptions.locationUnder(s.library, {
      'trackId': seedTrackId(0, 2).value,
    });

    await tester.tap(
      find.descendant(of: _row(2), matching: find.byType(OffbeatIconButton)),
    );
    await s.settleData();
    expect(s.location(), _plain(options));

    s.router.pop();
    await s.settleData();
    await _scrollTo(tester, find.byType(AlbumCreditsLink));
    await tester.tap(find.byType(AlbumCreditsLink));
    await s.settleData();
    expect(
      s.location(),
      _plain(
        ShellScreens.trackInfo.locationUnder(
          ShellScreens.trackOptions.locationUnder(s.library, {
            'trackId': seedTrackId(0, 0).value,
          }),
        ),
      ),
    );
  });

  testWidgets('the artist link opens the artist below the same tab', (
    tester,
  ) async {
    final s = await _openAlbum(tester);
    await tester.tap(find.widgetWithText(AlbumArtistLink, 'Mira Solanke'));
    await s.settleData();
    expect(
      s.location(),
      _plain(
        ShellScreens.artist.locationUnder(s.library, {
          'artistId': seedArtistId(1).value,
        }),
      ),
    );
    expect(s.location(), startsWith('/x/library/'));
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final textScale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $textScale', (tester) async {
        setScreen(tester, size, textScale);
        await _openAlbum(tester);
        expect(tester.takeException(), isNull);
        await _scrollTo(tester, find.byType(AlbumCreditsLink));
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(AlbumCreditsLink)).height,
          greaterThanOrEqualTo(48),
        );
        await tester.scrollUntilVisible(
          find.byType(OffbeatBadge),
          -200,
          scrollable: _scroll(),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
