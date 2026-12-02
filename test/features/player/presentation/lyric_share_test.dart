// WI-049: the Lyric share card (S-38) in the app on fakes, Studio: opened
// from the Lyrics tab's "Share lines" with the picked lines or three from
// the line sung now; the song's title, artist and accent; styles and
// formats; Share renders the card at 3× and hands the PNG to the share
// sheet (a fake); a failed share says so; Close goes back to the lyrics; no
// lyrics; layout at two sizes × two text scales. Fictional lyrics.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyric_share_controller.dart';
import 'package:offbeat_music/features/player/presentation/shared/lyric_share_page.dart';
import 'package:offbeat_music/features/player/presentation/shared/now_playing_controller.dart';
import 'package:offbeat_music/features/player/presentation/studio/lyric_share_card.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_lyric_share_view.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../../design/components/controls/harness.dart';
import '../../library/data/seeded_library.dart';
import 'now_playing_app.dart';
import 'now_playing_support.dart';

/// Twelve timed lines, one every 5 s from 0:05 (fictional).
final String _synced = [
  for (var i = 1; i <= 12; i++)
    '[00:${(i * 5).toString().padLeft(2, '0')}.00]Line $i of the tide',
].join('\n');

/// The share sheet: records what it was given, or fails.
class _Sharer {
  final shared = <(Uint8List, String)>[];
  bool fail = false;

  Future<void> call(Uint8List png, String name) async {
    if (fail) throw StateError('no share sheet');
    shared.add((png, name));
  }
}

final _l10n = AppLocalizationsEn();

(int, int) _pngSize(Uint8List png) {
  final data = ByteData.sublistView(png);
  return (data.getUint32(16), data.getUint32(20));
}

void main() {
  late _Sharer sharer;

  setUp(() => sharer = _Sharer());

  /// Opens the Lyrics tab in Studio with [lyrics] (none: no lyrics), at
  /// [at] in the song.
  Future<NowPlayingApp> openLyrics(
    WidgetTester tester, {
    String? lyrics,
    Size size = artboardPhone,
    Duration at = Duration.zero,
  }) async {
    useScreen(tester, size);
    final app = await NowPlayingApp.launch(
      tester,
      AppMode.studio,
      overrides: [imageSharerProvider.overrideWithValue(sharer.call)],
    );
    if (lyrics != null) {
      app.app.source.lyricsText[seedTrackId(0, 0)] = lyrics;
    }
    await app.open();
    app.router.go('${app.nowPlaying}/lyrics');
    await app.settleAll();
    if (at > Duration.zero) {
      await app.app.handler.seek(at);
      await app.settleAll();
    }
    return app;
  }

  /// Taps the Lyrics tab's share button ("Share lines", "Share 2 lines").
  Future<void> tapShareLines(WidgetTester tester, NowPlayingApp app) async {
    final button = find.textContaining(RegExp(r'^Share (lines|\d+ lines?)$'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await app.settleAll();
    expect(find.byType(LyricSharePage), findsOneWidget);
  }

  /// [text] on the card.
  Finder onCard(String text) => find.descendant(
    of: find.byType(LyricShareCard),
    matching: find.text(text),
  );

  /// Taps Share and lets the render finish.
  Future<void> share(WidgetTester tester, NowPlayingApp app) async {
    await tester.tap(find.widgetWithText(GestureDetector, 'Share').last);
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await app.settleAll();
  }

  testWidgets('the picked lines, with the song, in the Sleeve style', (
    tester,
  ) async {
    final app = await openLyrics(tester, lyrics: _synced);
    await tester.longPress(find.text('Line 3 of the tide').last);
    await app.settleAll();
    await tester.tap(find.text('Line 1 of the tide').last);
    await app.settleAll();
    await tapShareLines(tester, app);
    expect(app.location(), '/x/home/now-playing/lyrics/share');

    expect(onCard('Line 1 of the tide'), findsOneWidget);
    expect(onCard('Line 3 of the tide'), findsOneWidget);
    expect(onCard('Line 2 of the tide'), findsNothing);
    final track = app.container.read(nowPlayingTrackProvider)!;
    expect(onCard(track.title), findsOneWidget);
    expect(onCard(track.artist), findsOneWidget);
    expect(onCard('Offbeat'), findsOneWidget);
    // The artboard's copy.
    expect(find.text('Share lines'), findsOneWidget);
    for (final name in ['Portrait', 'Square', 'Wide']) {
      expect(find.text(name), findsOneWidget);
    }
    final palette = app.container.read(nowPlayingAccentProvider);
    final card = tester.widget<LyricShareCard>(find.byType(LyricShareCard));
    expect(card.colors, LyricCardColors.of(LyricCardStyle.sleeve, palette));
    expect(card.format, LyricCardFormat.portrait);
    // No text falls back to the error style (seen on the emulator before
    // the page had a Material of its own).
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: find.byType(LyricSharePage),
        matching: find.byType(RichText),
      ),
    )) {
      expect(
        paragraph.text.style?.decoration,
        isNot(TextDecoration.underline),
        reason: paragraph.text.toPlainText(),
      );
    }
  });

  testWidgets('nothing picked: three lines from the line sung now, fixed '
      'while the song plays on', (tester) async {
    final app = await openLyrics(
      tester,
      lyrics: _synced,
      at: const Duration(seconds: 21),
    );
    await tapShareLines(tester, app);
    for (final i in [4, 5, 6]) {
      expect(onCard('Line $i of the tide'), findsOneWidget);
    }
    expect(onCard('Line 7 of the tide'), findsNothing);
    await app.app.handler.seek(const Duration(seconds: 41));
    await app.settleAll();
    expect(onCard('Line 4 of the tide'), findsOneWidget);
    expect(onCard('Line 8 of the tide'), findsNothing);
  });

  testWidgets('plain lyrics can be shared too', (tester) async {
    final app = await openLyrics(
      tester,
      lyrics: 'Plain first line\nPlain second line\nPlain third\nPlain fourth',
    );
    await tapShareLines(tester, app);
    expect(onCard('Plain first line'), findsOneWidget);
    expect(onCard('Plain third'), findsOneWidget);
    expect(onCard('Plain fourth'), findsNothing);
  });

  testWidgets('a swatch picks the style; a chip the format', (tester) async {
    final app = await openLyrics(tester, lyrics: _synced);
    await tapShareLines(tester, app);
    LyricShareCard card() =>
        tester.widget<LyricShareCard>(find.byType(LyricShareCard));

    await tester.tap(
      find.byKey(StudioLyricShareView.swatchKey(LyricCardStyle.paper)),
    );
    await app.settleAll();
    expect(
      card().colors,
      LyricCardColors(OffbeatColors.light.bg, OffbeatColors.light.text1),
    );

    await tester.tap(find.text('Wide'));
    await app.settleAll();
    expect(card().format, LyricCardFormat.wide);
    // The preview keeps the card's shape: 16:9.
    final preview = tester.getSize(
      find.ancestor(
        of: find.byType(LyricShareCard),
        matching: find.byType(AspectRatio),
      ),
    );
    expect(preview.width / preview.height, closeTo(16 / 9, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the style swatches are a radio group for screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final app = await openLyrics(tester, lyrics: _synced);
    await tapShareLines(tester, app);
    final sleeve = tester.getSemantics(
      find.byKey(StudioLyricShareView.swatchKey(LyricCardStyle.sleeve)),
    );
    expect(sleeve.label, 'Sleeve');
    expect(sleeve.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
    expect(sleeve.flagsCollection.isChecked, isNotNull);
    semantics.dispose();
  });

  for (final format in LyricCardFormat.values) {
    testWidgets('Share hands the share sheet the card as a PNG of '
        '${format.pixels.width.toInt()} × ${format.pixels.height.toInt()} '
        '(${format.name})', (tester) async {
      final app = await openLyrics(tester, lyrics: _synced);
      await tapShareLines(tester, app);
      if (format != LyricCardFormat.portrait) {
        await tester.tap(
          find.text(StudioLyricShareView.formatName(_l10n, format)),
        );
        await app.settleAll();
      }
      await share(tester, app);
      expect(sharer.shared, hasLength(1));
      final (png, name) = sharer.shared.single;
      expect(name, 'offbeat-lyrics.png');
      expect(png.sublist(1, 4), 'PNG'.codeUnits);
      expect(_pngSize(png), (
        format.pixels.width.toInt(),
        format.pixels.height.toInt(),
      ));
      // Still on the card; nothing went wrong.
      expect(find.byType(LyricSharePage), findsOneWidget);
      expect(find.text("Couldn't share the card. Try again."), findsNothing);
    });
  }

  testWidgets('a failed share says so; the next try clears it', (tester) async {
    final app = await openLyrics(tester, lyrics: _synced);
    await tapShareLines(tester, app);
    sharer.fail = true;
    await share(tester, app);
    expect(find.text("Couldn't share the card. Try again."), findsOneWidget);
    expect(tester.takeException(), isNull);

    sharer.fail = false;
    await share(tester, app);
    expect(sharer.shared, hasLength(1));
    expect(find.text("Couldn't share the card. Try again."), findsNothing);
  });

  testWidgets('Close goes back to the lyrics, the picks kept', (tester) async {
    final app = await openLyrics(tester, lyrics: _synced);
    await tester.longPress(find.text('Line 2 of the tide').last);
    await app.settleAll();
    await tapShareLines(tester, app);
    await tester.tap(find.bySemanticsLabel('Close'));
    await app.settleAll();
    expect(app.location(), '/x/home/now-playing/lyrics');
    expect(find.text('Share 1 line'), findsOneWidget);
  });

  testWidgets('no lyrics: says so, and Share is off', (tester) async {
    final app = await openLyrics(tester);
    app.router.go('${app.nowPlaying}/lyrics/share');
    await app.settleAll();
    expect(find.byType(LyricSharePage), findsOneWidget);
    expect(find.text('No lyrics for this song'), findsOneWidget);
    expect(find.byType(LyricShareCard), findsNothing);
    await tester.tap(find.text('Share'));
    await app.settleAll();
    expect(sharer.shared, isEmpty);
  });

  for (final size in screenSizes) {
    for (final scale in textScales) {
      for (final format in LyricCardFormat.values) {
        testWidgets('lays out at ${size.width.round()} × '
            '${size.height.round()}, text × $scale, ${format.name}', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final app = await openLyrics(tester, lyrics: _synced, size: size);
          await tapShareLines(tester, app);
          final chip = find.text(
            StudioLyricShareView.formatName(_l10n, format),
          );
          await tester.ensureVisible(chip);
          await tester.tap(chip);
          await app.settleAll();
          expect(tester.takeException(), isNull);
          // The card keeps its size whatever the screen.
          expect(tester.getSize(find.byType(LyricShareCard)), format.size);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        });
      }
    }
  }
}
