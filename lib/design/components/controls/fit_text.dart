import 'package:flutter/widgets.dart';

/// One line of text that never loses a sliver: when it is a little too
/// wide for its box, it narrows along the font's width axis (`wdth`, Bricolage
/// Grotesque 75–100) by at most [maxCondense] before it ellipsises (WI-031
/// AC3, the BUG-001 regression: "Rain on the window" is 132.5 px on a
/// 132 px card and was cut to "Rain on the windo…").
///
/// Text that fits is drawn as given. Text that fits at some width between
/// the style's and [maxCondense] narrower is drawn at the widest such
/// width. Longer text is drawn as given and ellipsised. A style without a
/// `wdth` variation is never narrowed.
class OffbeatFitText extends StatelessWidget {
  const OffbeatFitText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  /// How much narrower than its style the text may be drawn: 3 % of the
  /// width axis, too little to see beside its neighbours.
  static const double maxCondense = 0.03;

  /// The width-axis tag of a variable font.
  static const String widthAxis = 'wdth';

  /// Steps of the search for the widest width that fits.
  static const int _searchSteps = 6;

  /// The style [text] is drawn in within [maxWidth]: [style] itself, or
  /// [style] narrowed just enough to fit. Exposed for tests.
  static TextStyle fittedStyle(
    String text,
    TextStyle style,
    double maxWidth, {
    TextScaler textScaler = TextScaler.noScaling,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    bool fits(TextStyle candidate) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: candidate),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final width = painter.maxIntrinsicWidth;
      painter.dispose();
      return width <= maxWidth;
    }

    if (!maxWidth.isFinite || fits(style)) return style;
    final variations = style.fontVariations ?? const <FontVariation>[];
    final axis = variations.indexWhere((v) => v.axis == widthAxis);
    if (axis < 0) return style;
    final full = variations[axis].value;
    TextStyle at(double width) => style.copyWith(
      fontVariations: [
        for (final (i, v) in variations.indexed)
          i == axis ? FontVariation(widthAxis, width) : v,
      ],
    );

    var narrow = full * (1 - maxCondense);
    if (!fits(at(narrow))) return style;
    var wide = full;
    for (var i = 0; i < _searchSteps; i++) {
      final middle = (narrow + wide) / 2;
      if (fits(at(middle))) {
        narrow = middle;
      } else {
        wide = middle;
      }
    }
    return at(narrow);
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        text,
        textAlign: textAlign,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: fittedStyle(
          text,
          style,
          constraints.maxWidth,
          textScaler: scaler,
          textDirection: direction,
        ),
      ),
    );
  }
}
