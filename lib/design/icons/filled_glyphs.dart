// The five Lucide shapes that `design-direction.md` §5 shows filled (liked,
// play and pause, skip). An icon font only draws outlines, so these are
// painted from the Lucide 1.84.0 path data (`lucide-static`
// `icon-nodes.json`), the release the `flutter_lucide` font is built from.
// Owner decision 2026-11-30, recorded in ADR-007 and WI-017.
//
// Lucide licence (applies to the path data below):
//
// ISC License
//
// Copyright (c) 2026 Lucide Icons and Contributors
//
// Permission to use, copy, modify, and/or distribute this software for any
// purpose with or without fee is hereby granted, provided that the above
// copyright notice and this permission notice appear in all copies.
//
// THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
// WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
// MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
// ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
// WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
// ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR
// IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
import 'package:flutter/widgets.dart';

import 'offbeat_icons.dart';

/// Lucide's grid: every icon is drawn on 24 × 24 units with a 2-unit stroke,
/// round caps and joins.
abstract final class LucideGrid {
  static const double size = 24;
  static const double stroke = 2;
}

/// Paths of the filled shapes on the 24-unit grid, keyed by the font icon
/// they stand in for. SVG arcs (`a`/`A`) become [Path.arcToPoint]; sweep
/// flag 1 is `clockwise: true` (y points down in both).
abstract final class FilledGlyphs {
  /// Icons that have a filled shape.
  static final Map<IconData, Path Function()> _paths = {
    OffbeatIcons.heart: _heart,
    OffbeatIcons.play: _play,
    OffbeatIcons.pause: _pause,
    OffbeatIcons.skipBack: _skipBack,
    OffbeatIcons.skipForward: _skipForward,
  };

  /// The icons [pathFor] knows.
  static Iterable<IconData> get icons => _paths.keys;

  /// Whether [icon] has a filled shape.
  static bool has(IconData icon) => _paths.containsKey(icon);

  /// The shape of [icon] on the 24-unit grid, or null if it has none.
  static Path? pathFor(IconData icon) => _paths[icon]?.call();

  // M2 9.5a5.5 5.5 0 0 1 9.591-3.676.56.56 0 0 0 .818 0A5.49 5.49 0 0 1 22
  // 9.5c0 2.29-1.5 4-3 5.5l-5.492 5.313a2 2 0 0 1-3 .019L5 15c-1.5-1.5-3-3.2
  // -3-5.5
  static Path _heart() => Path()
    ..moveTo(2, 9.5)
    ..relativeArcToPoint(
      const Offset(9.591, -3.676),
      radius: const Radius.circular(5.5),
    )
    ..relativeArcToPoint(
      const Offset(0.818, 0),
      radius: const Radius.circular(0.56),
      clockwise: false,
    )
    ..arcToPoint(const Offset(22, 9.5), radius: const Radius.circular(5.49))
    ..relativeCubicTo(0, 2.29, -1.5, 4, -3, 5.5)
    ..relativeLineTo(-5.492, 5.313)
    ..relativeArcToPoint(
      const Offset(-3, 0.019),
      radius: const Radius.circular(2),
    )
    ..lineTo(5, 15)
    ..relativeCubicTo(-1.5, -1.5, -3, -3.2, -3, -5.5)
    ..close();

  // M5 5a2 2 0 0 1 3.008-1.728l11.997 6.998a2 2 0 0 1 .003 3.458l-12 7A2 2 0
  // 0 1 5 19z
  static Path _play() => Path()
    ..moveTo(5, 5)
    ..relativeArcToPoint(
      const Offset(3.008, -1.728),
      radius: const Radius.circular(2),
    )
    ..relativeLineTo(11.997, 6.998)
    ..relativeArcToPoint(
      const Offset(0.003, 3.458),
      radius: const Radius.circular(2),
    )
    ..relativeLineTo(-12, 7)
    ..arcToPoint(const Offset(5, 19), radius: const Radius.circular(2))
    ..close();

  // rect x 14 y 3 w 5 h 18 rx 1; rect x 5 y 3 w 5 h 18 rx 1
  static Path _pause() => Path()
    ..addRRect(RRect.fromLTRBR(14, 3, 19, 21, const Radius.circular(1)))
    ..addRRect(RRect.fromLTRBR(5, 3, 10, 21, const Radius.circular(1)));

  // M17.971 4.285A2 2 0 0 1 21 6v12a2 2 0 0 1-3.029 1.715l-9.997-5.998a2 2 0
  // 0 1-.003-3.432z  M3 20V4
  static Path _skipBack() => Path()
    ..moveTo(17.971, 4.285)
    ..arcToPoint(const Offset(21, 6), radius: const Radius.circular(2))
    ..relativeLineTo(0, 12)
    ..relativeArcToPoint(
      const Offset(-3.029, 1.715),
      radius: const Radius.circular(2),
    )
    ..relativeLineTo(-9.997, -5.998)
    ..relativeArcToPoint(
      const Offset(-0.003, -3.432),
      radius: const Radius.circular(2),
    )
    ..close()
    ..moveTo(3, 20)
    ..lineTo(3, 4);

  // M21 4v16  M6.029 4.285A2 2 0 0 0 3 6v12a2 2 0 0 0 3.029 1.715l9.997
  // -5.998a2 2 0 0 0 .003-3.432z
  static Path _skipForward() => Path()
    ..moveTo(21, 4)
    ..relativeLineTo(0, 16)
    ..moveTo(6.029, 4.285)
    ..arcToPoint(
      const Offset(3, 6),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..relativeLineTo(0, 12)
    ..relativeArcToPoint(
      const Offset(3.029, 1.715),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..relativeLineTo(9.997, -5.998)
    ..relativeArcToPoint(
      const Offset(0.003, -3.432),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..close();
}
