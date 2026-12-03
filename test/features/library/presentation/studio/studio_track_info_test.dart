// WI-046 session 1: Studio's Track info (S-54, `B-S54-TrackInfo`) in the
// app, on the seeded library (song 0/0 "Salt No. 1" by Mira Solanke on
// "Low Tide Radio", a FLAC file in Music/Mira Solanke/Low Tide Radio,
// played five times): the ways in (Track options' "Track info", Album's
// "Credits and details"), the artboard's groups with the song's real
// values, a tag edit shown at once, Edit tags, Back, a song that is gone,
// and the layout at two phone sizes and two text sizes.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/buttons.dart';
import 'package:offbeat_music/design/components/music/artwork.dart';
import 'package:offbeat_music/design/tokens/typography.dart';
import 'package:offbeat_music/features/library/data/drift_track_repository.dart';
import 'package:offbeat_music/features/library/domain/media_id.dart';
import 'package:offbeat_music/features/library/domain/tag_override.dart';
import 'package:offbeat_music/features/library/presentation/shared/library_parts.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_info_page.dart';
import 'package:offbeat_music/features/library/presentation/shared/track_options.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_album_view.dart';
import 'package:offbeat_music/features/library/presentation/studio/studio_track_info_view.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../../data/seeded_library.dart';
import '../library_app.dart';

final _id = seedTrackId(0, 0);
final _seed = seedTrack(0, 0);

String _options(LibraryApp s, [MediaId? id]) => ShellScreens.trackOptions
    .locationUnder(s.library, {'trackId': (id ?? _id).value});

String _info(LibraryApp s, [MediaId? id]) =>
    ShellScreens.trackInfo.locationUnder(_options(s, id));

/// Track info of song 0/0, opened from its Track options below the
/// Library tab.
Future<LibraryApp> _openInfo(WidgetTester tester) async {
  final s = await LibraryApp.launch(tester, AppMode.studio);
  s.router.go(_options(s));
  await s.settleData();
  final item = find.widgetWithText(LibrarySheetItem, 'Track info');
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await s.settleData();
  expect(find.byType(TrackInfoPage), findsOneWidget);
  return s;
}

/// The value line beside [label].
String _value(WidgetTester tester, String label) {
  final row = find.ancestor(
    of: find.text(label),
    matching: find.byType(MergeSemantics),
  );
  final texts = tester
      .widgetList<Text>(find.descendant(of: row, matching: find.byType(Text)))
      .map((t) => t.data)
      .toList();
  expect(texts.first, label);
  return texts.last!;
}

Finder _scroll() => find.descendant(
  of: find.byType(StudioTrackInfoView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 120, scrollable: _scroll());
  await tester.pumpAndSettle();
}

void _setScreen(WidgetTester tester, Size size, double textScale) {
  tester.view
    ..physicalSize = size * 3
    ..devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// BUG-014: every `Text` on Track info resolves to the kit's type, not
/// Flutter's fallback (`MaterialApp`'s error style: a yellow double
/// underline in a monospace face), which shows when the view has no
/// `Material` above it. Returns how many lines were checked.
int _expectKitText(WidgetTester tester) {
  final texts = find.descendant(
    of: find.byType(StudioTrackInfoView),
    matching: find.byType(Text),
  );
  var checked = 0;
  for (final element in texts.evaluate()) {
    final text = element.widget as Text;
    final style = DefaultTextStyle.of(element).style.merge(text.style);
    final line = text.data ?? text.textSpan?.toPlainText();
    expect(
      style.decoration ?? TextDecoration.none,
      TextDecoration.none,
      reason: '"$line" is underlined',
    );
    expect(
      style.decorationStyle,
      isNot(TextDecorationStyle.double),
      reason: '"$line" has the fallback double underline',
    );
    expect(style.fontFamily, OffbeatType.fontFamily, reason: '"$line"');
    checked++;
  }
  return checked;
}

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  testWidgets('Track options\' "Track info" opens the song\'s details above '
      'the sheet: the artboard\'s groups with its real values', (tester) async {
    final s = await _openInfo(tester);
    expect(s.location(), Uri.decodeComponent(_info(s)));

    // Header: the 64 px sleeve, the title and "Artist, Album".
    expect(
      tester.getSize(find.byType(OffbeatArtwork).last),
      const Size.square(64),
    );
    expect(find.text(_seed.title), findsOneWidget);
    expect(find.text('Mira Solanke, Low Tide Radio'), findsOneWidget);

    // The file: no bitrate, sample rate or size in the seed, so FLAC alone.
    expect(_value(tester, 'Format'), 'FLAC');
    expect(_value(tester, 'Length'), '2:31');
    expect(
      _value(tester, 'Location'),
      'Music / Mira Solanke / Low Tide Radio / ${_seed.fileName}',
    );
    expect(find.text('Bitrate'), findsNothing);
    expect(find.text('Size'), findsNothing);
    expect(find.text('ReplayGain'), findsNothing);

    await _scrollTo(tester, find.text('Added'));
    expect(find.text('Credits'), findsOneWidget);
    expect(_value(tester, 'Genre'), 'Indie');
    expect(_value(tester, 'Track'), '1');
    expect(_value(tester, 'Released'), '2010');
    expect(find.text('Your listening'), findsOneWidget);
    expect(_value(tester, 'Plays'), '5');
    expect(find.text('Last played'), findsOneWidget);
    expect(
      _value(tester, 'Added'),
      DateFormat('d MMMM y', 'en').format(seedStart.toLocal()),
    );
  });

  testWidgets('Back returns to the sheet; the tag button opens Edit tags '
      'for the same song', (tester) async {
    final s = await _openInfo(tester);

    final edit = find.bySemanticsLabel('Edit tags');
    expect(edit, findsOneWidget);
    final button = find.byWidgetPredicate(
      (w) => w is OffbeatIconButton && w.semanticLabel == 'Edit tags',
    );
    expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    await tester.tap(edit);
    await s.settleData();
    expect(
      s.location(),
      Uri.decodeComponent(ShellScreens.tagEditor.locationUnder(_options(s))),
    );

    s.router.pop();
    await s.settleData();
    expect(find.byType(TrackInfoPage), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await s.settleData();
    expect(s.location(), Uri.decodeComponent(_options(s)));
    expect(find.byType(TrackOptionsSheet), findsOneWidget);
  });

  testWidgets('Album\'s "Credits and details" lands on the album\'s first '
      'song', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(
      ShellScreens.album.locationUnder(s.library, {
        'albumId': seedAlbumId(0).value,
      }),
    );
    await s.settleData();
    final link = find.byType(AlbumCreditsLink);
    await tester.scrollUntilVisible(
      link,
      120,
      scrollable: find
          .descendant(
            of: find.byType(StudioAlbumView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(link);
    await s.settleData();

    expect(find.byType(TrackInfoPage), findsOneWidget);
    expect(find.text(_seed.title), findsOneWidget);
    expect(_value(tester, 'Format'), 'FLAC');
  });

  testWidgets('a tag edit shows at once (the override is read with the '
      'song)', (tester) async {
    final s = await _openInfo(tester);
    await tester.runAsync(
      () => DriftTrackRepository(s.db).saveOverride(
        TagOverride(
          trackId: _id,
          title: 'Salt in the Wiring',
          year: 2025,
          updatedAt: DateTime.utc(2026, 12, 2),
        ),
      ),
    );
    await s.settleData();
    expect(find.text('Salt in the Wiring'), findsOneWidget);
    expect(find.text(_seed.title), findsNothing);
    await _scrollTo(tester, find.text('Released'));
    expect(_value(tester, 'Released'), '2025');
  });

  testWidgets('a song that is not in the library says so, with no tag '
      'button', (tester) async {
    final s = await LibraryApp.launch(tester, AppMode.studio);
    s.router.go(_info(s, MediaId.mediaStore(999999)));
    await s.settleData();
    expect(find.byType(TrackInfoPage), findsOneWidget);
    expect(find.text('This song isn\'t in your library any more'), findsOne);
    expect(find.bySemanticsLabel('Edit tags'), findsNothing);
    expect(find.text('Format'), findsNothing);
  });

  for (final theme in const [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('every line is in the kit\'s type, never the fallback '
        'style, in ${theme.name} (BUG-014)', (tester) async {
      final s = await _openInfo(tester);
      if (theme != ThemeMode.dark) {
        await tester.runAsync(
          () => s.container.read(themeModeSettingProvider.notifier).set(theme),
        );
        await tester.pumpAndSettle();
      }
      expect(
        Theme.of(tester.element(find.byType(StudioTrackInfoView))).brightness,
        theme == ThemeMode.light ? Brightness.light : Brightness.dark,
      );
      // The header and the file group, then the rest once scrolled in.
      expect(_expectKitText(tester), greaterThan(5));
      await _scrollTo(tester, find.text('Added'));
      expect(_expectKitText(tester), greaterThan(5));
    });
  }

  for (final size in const [Size(360, 640), Size(430, 932)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('lays out without overflow at ${size.width.toInt()} × '
          '${size.height.toInt()}, text × $scale', (tester) async {
        _setScreen(tester, size, scale);
        await _openInfo(tester);
        expect(tester.takeException(), isNull);
        await _scrollTo(tester, find.text('Added'));
        expect(tester.takeException(), isNull);
        // Every line keeps its name and value whole.
        expect(_value(tester, 'Plays'), '5');
      });
    }
  }
}
