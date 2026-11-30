import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show immutable;

/// The chart "data tone" of an accent (`design-direction.md` §2.5): the
/// accent's hue at OKLCH lightness [dataToneLightness], with chroma raised to
/// at least [dataToneMinChroma] (kept when already higher).
///
/// A line-for-line port of `design/gen/datatone.js` (same matrices, same
/// clamping and rounding), so the result is the hex the generator prints.
/// Alpha is ignored; the result is opaque.
Color dataTone(Color accent) {
  final o = Oklch.fromColor(accent);
  return Oklch(
    dataToneLightness,
    math.max(o.chroma, dataToneMinChroma),
    o.hue,
  ).toColor();
}

/// OKLCH lightness of every data tone.
const double dataToneLightness = 0.69;

/// Chroma floor of every data tone.
const double dataToneMinChroma = 0.11;

/// A colour in OKLCH: lightness 0–1, chroma, hue in radians (as `Math.atan2`
/// returns it in `datatone.js`).
@immutable
class Oklch {
  const Oklch(this.lightness, this.chroma, this.hue);

  /// From an sRGB colour (alpha ignored).
  factory Oklch.fromColor(Color c) {
    final r = _linear(_channel(c.r));
    final g = _linear(_channel(c.g));
    final b = _linear(_channel(c.b));
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    final lightness = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s;
    final a = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
    final bb = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
    return Oklch(lightness, math.sqrt(a * a + bb * bb), math.atan2(bb, a));
  }

  final double lightness;
  final double chroma;

  /// Radians.
  final double hue;

  /// To an opaque sRGB colour; out-of-gamut channels are clamped, as in
  /// `datatone.js`.
  Color toColor() {
    final a = chroma * math.cos(hue);
    final b = chroma * math.sin(hue);
    final l = _cube(lightness + 0.3963377774 * a + 0.2158037573 * b);
    final m = _cube(lightness - 0.1055613458 * a - 0.0638541728 * b);
    final s = _cube(lightness - 0.0894841775 * a - 1.291485548 * b);
    final r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
    final g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
    final bl = -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s;
    return Color.fromARGB(0xFF, _gamma(r), _gamma(g), _gamma(bl));
  }

  /// Euclidean distance in OKLab (ΔE OK) between two colours.
  static double deltaE(Color x, Color y) {
    final p = Oklch.fromColor(x);
    final q = Oklch.fromColor(y);
    final da = p.chroma * math.cos(p.hue) - q.chroma * math.cos(q.hue);
    final db = p.chroma * math.sin(p.hue) - q.chroma * math.sin(q.hue);
    final dl = p.lightness - q.lightness;
    return math.sqrt(dl * dl + da * da + db * db);
  }

  /// 8-bit channel value, as `parseInt(hex)` gives it in the generator.
  static int _channel(double unit) => (unit * 255).round();

  static double _linear(int c) {
    final v = c / 255;
    return v <= 0.04045
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  static int _gamma(double c) {
    final v = c <= 0.0031308
        ? 12.92 * c
        : 1.055 * math.pow(c, 1 / 2.4).toDouble() - 0.055;
    // JS Math.round and Dart round() agree for the non-negative values here.
    return (v.clamp(0.0, 1.0) * 255).round();
  }

  /// `Math.cbrt`: also defined for negative input.
  static double _cbrt(double x) =>
      x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();

  static double _cube(double x) => x * x * x;
}
