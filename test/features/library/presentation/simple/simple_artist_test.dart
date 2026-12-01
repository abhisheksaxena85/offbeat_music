// WI-034 session 3: Simple's Artist (S-22, `A-S22-Artist`) in the app, on
// the seeded library (artist 1 "Mira Solanke": albums 0–2, 30 fictional
// songs, 0/0 and 0/1 played): the artboard's parts with real data, Play /
// Shuffle / a popular song with the artist as the queue's source (WI-055),
// album cards and "more", a gone artist, and the layout at two phone sizes
// and two text sizes.
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/artist_collage.dart';
import 'package:offbeat_music/design/components/music/card.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/presentation/simple/simple_artist_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

Future<LibraryApp> _openArtist(WidgetTester tester, {MediaId? artist}) async {
  final s = await LibraryApp.launch(tester, AppMode.simple);
  s.router.go(
    ShellScreens.artist.locationUnder(s.library, {
      'artistId': (artist ?? seedArtistId(1)).value,
    }),
  );
  await s.settleData();
  expect(find.byType(SimpleArtistView), findsOneWidget);
  return s;
}

Finder _row(MediaId track) => find.byWidgetPredicate(
  (w) => w is OffbeatTrackRow && w.title == seedTrack(0, _n(track)).title,
);

int _n(MediaId track) => int.parse(track.value.split(':').last) - 1001;

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

Finder _card(String title) => find.widgetWithText(OffbeatCard, title);

Finder _scroll() => find.descendant(
  of: find.byType(SimpleArtistView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: _scroll());
  await tester.pumpAndSettle();
}

String _plain(String location) => Uri.decodeComponent(location);

void main() {
  testWidgets('the artboard\'s parts: picture from the album sleeves, name, '
      'counts, Play, Shuffle, Popular by plays, Albums newest first', (
    tester,
  ) async {
    await _openArtist(tester);

    final collage = tester.widget<OffbeatArtistCollage>(
      find.byType(OffbeatArtistCollage),
    );
    expect(collage.size, 120);
    // Three albums: one sleeve fills the circle (the newest's).
    expect(collage.sleeves, hasLength(3));
    expect(find.text('Mira Solanke'), findsOneWidget);
    expect(find.text('3 albums, 30 songs in your library'), findsOneWidget);
    expect(_pill('Play'), findsOneWidget);
    expect(_pill('Shuffle'), findsOneWidget);
    expect(find.text('Popular'), findsOneWidget);

    final rows = tester.widgetList<OffbeatTrackRow>(
      find.byType(OffbeatTrackRow),
    );
    expect(rows.first.title, seedTrack(0, 0).title);
    expect(rows.first.subtitle, 'Low Tide Radio');
    expect(rows.first.trailing, OffbeatTrackTrailing.more);
    expect(tester.getSize(_row(seedTrackId(0, 0))).height, 60);

    await _scrollTo(tester, find.text('Albums'));
    final cards = tester.widgetList<OffbeatCard>(find.byType(OffbeatCard));
    expect(cards.map((c) => (c.title, c.subtitle)), [
      ('Harbour Sessions', '2012'),
      ('Slack Water EP', '2011'),
      ('Low Tide Radio', '2010'),
    ]);
    expect(cards.first.size, 132);
  });

  testWidgets('Play: every song in album order as the artist; Shuffle: '
      'shuffled; a popular song: the popular songs from it', (tester) async {
    final s = await _openArtist(tester);
    final handler = s.app.handler;
    final source = ArtistPlaySource(seedArtistId(1));

    await tester.tap(_row(seedTrackId(0, 1)));
    await s.settlePlayback();
    expect(handler.queueSource, source);
    expect(handler.queue.value, hasLength(5));
    expect(handler.playbackState.value.queueIndex, 1);
    await tester.pump();
    expect(
      tester.widget<OffbeatTrackRow>(_row(seedTrackId(0, 1))).current,
      isTrue,
    );

    await tester.tap(_pill('Shuffle'));
    await s.settlePlayback();
    expect(handler.queueSource, source);
    expect(handler.queue.value, hasLength(30));
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.all,
    );

    await tester.tap(_pill('Play'));
    await s.settlePlayback();
    expect(handler.queueSource, source);
    expect(handler.queue.value.first.id, seedTrackId(2, 0).value);
    expect(handler.playbackState.value.queueIndex, 0);
    expect(
      handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.none,
    );
    await s.stopPlayback();
  });

  testWidgets('an album card opens the album, "more" opens Track options, '
      'below the same tab', (tester) async {
    final s = await _openArtist(tester);

    await tester.tap(
      find.descendant(
        of: _row(seedTrackId(0, 0)),
        matching: find.byType(OffbeatIconButton),
      ),
    );
    await s.settleData();
    expect(
      s.location(),
      _plain(
        ShellScreens.trackOptions.locationUnder(s.library, {
          'trackId': seedTrackId(0, 0).value,
        }),
      ),
    );
    s.router.pop();
    await s.settleData();

    await _scrollTo(tester, _card('Slack Water EP'));
    await tester.tap(_card('Slack Water EP'));
    await s.settleData();
    expect(
      s.location(),
      _plain(
        ShellScreens.album.locationUnder(s.library, {
          'albumId': seedAlbumId(1).value,
        }),
      ),
    );
    expect(find.text('Slack Water EP'), findsWidgets);
  });

  testWidgets('an artist not in the library says so', (tester) async {
    await _openArtist(tester, artist: MediaId.mediaStore(999));
    expect(find.text('This artist isn\'t here any more'), findsOneWidget);
    expect(find.text('Their songs are no longer on this phone.'), findsOne);
    expect(_pill('Play'), findsNothing);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final textScale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $textScale', (tester) async {
        setScreen(tester, size, textScale);
        await _openArtist(tester);
        expect(tester.takeException(), isNull);
        await _scrollTo(tester, _card('Low Tide Radio'));
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          _pill('Play'),
          -200,
          scrollable: _scroll(),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(_pill('Play')).height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
