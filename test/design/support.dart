import 'dart:math' as math;
import 'dart:ui';

/// `#RRGGBB`, upper case, as written in `design-direction.md`. Alpha dropped.
String hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Colour from `#RRGGBB`, opaque.
Color fromHex(String h) =>
    Color(0xFF000000 | int.parse(h.substring(1), radix: 16));

/// WCAG 2.x contrast ratio of two opaque colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
