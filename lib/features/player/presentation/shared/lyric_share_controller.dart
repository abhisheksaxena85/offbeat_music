import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/rendering.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../design/accent/accent_palette.dart';
import '../../../../design/tokens/colors.dart';
import '../../domain/lyric_lines.dart';
import 'lyrics_controller.dart';

part 'lyric_share_controller.g.dart';

// The Lyric share card's logic (S-38 `B-S38-LyricShare`, Studio only;
// WI-049): which lines go on the card, its four styles and three formats,
// the render of the card to a PNG at 3× and the system share sheet. The
// lines are picked in the Lyrics tab (`lyricsSelectionProvider`).

/// The card's colour styles, in the artboard's order.
enum LyricCardStyle { sleeve, reversed, night, paper }

/// The card's shapes (the artboard's "Portrait", "Square", "Wide" chips).
/// [size] is the card in logical pixels; the shared image is [pixels]
/// ([pixelRatio] ×): 1080 × 1350 (4:5), 1080 × 1080 and 1920 × 1080
/// (16:9), the sizes photo and story apps take without cropping.
enum LyricCardFormat {
  portrait(Size(360, 450)),
  square(Size(360, 360)),
  wide(Size(640, 360));

  const LyricCardFormat(this.size);

  final Size size;

  /// The image is rendered at this many pixels per logical pixel.
  static const double pixelRatio = 3;

  /// The image's size in pixels.
  Size get pixels => size * pixelRatio;
}

/// A card style's background and text colours.
@immutable
final class LyricCardColors {
  const LyricCardColors(this.background, this.foreground);

  /// [style]'s colours for a song whose accent is [palette] (WI-016):
  ///
  /// - Sleeve: the song's glow (tone ≤ 22) with its accent (tone 80) for
  ///   the words: the artboard's dark sleeve colour with its light one.
  /// - Reversed: the accent with `on-accent` ink, since text on the accent
  ///   is always on-accent (`design-direction.md` §2.2, readability guard).
  /// - Night: Soot with Paper (`bg` / `text-1` of the dark theme).
  /// - Paper: Bone with Ink (`bg` / `text-1` of the light theme).
  factory LyricCardColors.of(LyricCardStyle style, AccentPalette palette) =>
      switch (style) {
        LyricCardStyle.sleeve => LyricCardColors(
          palette.glow,
          palette.accentDark,
        ),
        LyricCardStyle.reversed => LyricCardColors(
          palette.accentDark,
          palette.onAccent,
        ),
        LyricCardStyle.night => LyricCardColors(
          OffbeatColors.dark.bg,
          OffbeatColors.dark.text1,
        ),
        LyricCardStyle.paper => LyricCardColors(
          OffbeatColors.light.bg,
          OffbeatColors.light.text1,
        ),
      };

  final Color background;
  final Color foreground;

  @override
  bool operator ==(Object other) =>
      other is LyricCardColors &&
      other.background == background &&
      other.foreground == foreground;

  @override
  int get hashCode => Object.hash(background, foreground);
}

/// The lines a share card holds.
abstract final class LyricShare {
  /// The most lines one card holds; a line picked beyond it is refused
  /// (the card's type shrinks to fit the lines it holds).
  static const int maxLines = LyricsSelection.maxLines;

  /// Lines a card holds when none were picked (the artboard draws three).
  static const int defaultLines = 3;

  /// The words on the card: the [selected] lines in song order; with none
  /// picked, [defaultLines] lines from the line sung now ([current], synced
  /// lyrics) or from the first line. Empty lines (instrumental breaks) are
  /// left out; indexes outside [lines] are ignored.
  static List<String> linesFor(
    LyricLines lines,
    Set<int> selected, {
    int? current,
  }) {
    final all = lines.lines;
    if (selected.isNotEmpty) {
      return [
        for (final i in selected.toList()..sort())
          if (i >= 0 && i < all.length && all[i].text.isNotEmpty) all[i].text,
      ];
    }
    final start = current != null && current >= 0 && current < all.length
        ? current
        : 0;
    return [
      for (final line in all.skip(start))
        if (line.text.isNotEmpty) line.text,
    ].take(defaultLines).toList();
  }

  /// The shared file's name.
  static const String fileName = 'offbeat-lyrics.png';

  /// [boundary] (the card at its format's logical size) as a PNG at
  /// [LyricCardFormat.pixelRatio] ×.
  static Future<Uint8List> render(RenderRepaintBoundary boundary) async {
    final image = await boundary.toImage(
      pixelRatio: LyricCardFormat.pixelRatio,
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}

/// Hands a PNG image to the system's share sheet.
typedef ImageSharer = Future<void> Function(Uint8List png, String fileName);

/// The system share sheet (share_plus, WI-038); tests replace it.
@riverpod
ImageSharer imageSharer(Ref ref) =>
    (png, fileName) => SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png', name: fileName)],
        fileNameOverrides: [fileName],
      ),
    );
