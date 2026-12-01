// WI-034 session 3: Studio's Artist (S-22, `B-S22-Artist`) in the app, on
// the seeded library: Follow / Following (= pin, shown in the Library's
// Pinned row), Shuffle as an icon button, 52 px popular rows with length
// and "more", "Fans also like" (artists sharing genres) opening those
// artists, and the layout at two phone sizes and two text sizes.
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/artist_collage.dart';
import 'package:offbeat_music/design/components/music/card.dart';
import 'package:offbeat_music/design/components/music/list_row.dart';
import 'package:offbeat_music/features/history/domain/play_source.dart';
import 'package:offbeat_music/features/library/domain/pin.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_artist_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

Future<LibraryApp> _openArtist(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.router.go(
    ShellScreens.artist.locationUnder(s.library, {
      'artistId': seedArtistId(1).value,
    }),
  );
  await s.settleData();
  expect(find.byType(StudioArtistView), findsOneWidget);
  return s;
}

Finder _pill(String label) => find.widgetWithText(OffbeatPillButton, label);

Finder _scroll() => find.descendant(
  of: find.byType(StudioArtistView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: _scroll());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the artboard\'s parts: 104 px picture, 48 px Play and '
      'Follow, the shuffle icon, 52 px rows with length and more, Albums, '
      'Fans also like', (tester) async {
    await _openArtist(tester);

    expect(
      tester
          .widget<OffbeatArtistCollage>(find.byType(OffbeatArtistCollage))
          .size,
      104,
    );
    expect(tester.getSize(_pill('Play')).height, 48);
    expect(tester.getSize(_pill('Follow')).height, 48);
    expect(find.bySemanticsLabel('Shuffle'), findsOne);
    final row = find.byType(OffbeatTrackRow).first;
    expect(
      tester.widget<OffbeatTrackRow>(row).trailing,
      OffbeatTrackTrailing.both,
    );
    expect(tester.getSize(row).height, 52);
    // No "About" (ADR-008).
    expect(find.text('About'), findsNothing);

    await _scrollTo(tester, find.text('Fans also like'));
    final fans = tester
        .widgetList<OffbeatCard>(find.byType(OffbeatCard))
        .where((c) => c.round)
        .toList();
    expect(fans, isNotEmpty);
    expect(fans.first.title, 'Élan Vital');
    expect(fans.first.size, 96);
    expect(fans.map((c) => c.title), isNot(contains('Mira Solanke')));
  });

  testWidgets('Follow pins the artist (Following); again unpins it', (
    tester,
  ) async {
    final s = await _openArtist(tester);

    await tester.tap(_pill('Follow'));
    await s.settleData();
    expect(_pill('Following'), findsOneWidget);
    expect(await s.storedPins(), [ArtistPin(seedArtistId(1))]);

    await tester.tap(_pill('Following'));
    await s.settleData();
    expect(_pill('Follow'), findsOneWidget);
    expect(await s.storedPins(), isEmpty);
  });

  testWidgets('the shuffle icon plays the artist shuffled, as the artist', (
    tester,
  ) async {
    final s = await _openArtist(tester);
    await tester.tap(find.bySemanticsLabel('Shuffle'));
    await s.settlePlayback();
    expect(s.app.handler.queueSource, ArtistPlaySource(seedArtistId(1)));
    expect(s.app.handler.queue.value, hasLength(30));
    expect(
      s.app.handler.playbackState.value.shuffleMode,
      AudioServiceShuffleMode.all,
    );
    await s.stopPlayback();
  });

  testWidgets('a "Fans also like" card opens that artist below the same tab', (
    tester,
  ) async {
    final s = await _openArtist(tester);
    final card = find.widgetWithText(OffbeatCard, 'Élan Vital');
    await _scrollTo(tester, card);
    await tester.tap(card);
    await s.settleData();
    expect(
      s.location(),
      Uri.decodeComponent(
        ShellScreens.artist.locationUnder(s.library, {
          'artistId': seedArtistId(5).value,
        }),
      ),
    );
    expect(find.text('Élan Vital'), findsWidgets);
  });

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final textScale in const [1.0, 2.0]) {
      testWidgets('lays out at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $textScale', (tester) async {
        setScreen(tester, size, textScale);
        await _openArtist(tester);
        expect(tester.takeException(), isNull);
        await _scrollTo(tester, find.text('Fans also like'));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
