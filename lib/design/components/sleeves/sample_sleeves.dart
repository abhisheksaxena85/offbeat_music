import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

// The design's sample sleeves (WI-018; moved from the debug gallery to
// `lib/app/first_run/` in WI-026, and here in WI-054 so `lib/features/` no
// longer imports them from `lib/app/`): S-02 Welcome fans three of them,
// S-06's mode previews fill both Homes with them, Home draws "Liked songs"
// and the mix covers with them, and the gallery shows them in every music
// component.

/// A sample sleeve from the design's catalogue, painted in code: two
/// colours and a geometric pattern (`design/gen/sleeves.js`, on a 512 grid).
/// Unknown ids paint a plain square.
@immutable
class SampleSleeve extends ImageProvider<SampleSleeve> {
  const SampleSleeve(this.id, {this.pixels = defaultPixels})
    : assert(pixels > 0);

  final String id;

  /// Edge of the painted image in pixels.
  final int pixels;

  /// [pixels] when not given: enough for rows, tiles and cards. Welcome's
  /// large sleeves ask for their size on the screen.
  static const int defaultPixels = 256;

  @override
  Future<SampleSleeve> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    SampleSleeve key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    SynchronousFuture(ImageInfo(image: _paint(key.id, key.pixels))),
  );

  static ui.Image _paint(String id, int pixels) {
    final (a, b, pattern) = _sleeves[id] ?? (0xFF35302B, 0xFF988F84, 'none');
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixels / 512);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 512, 512),
      Paint()..color = Color(a),
    );
    final fb = Paint()..color = Color(b);
    final fa = Paint()..color = Color(a);
    switch (pattern) {
      case 'sun':
        canvas.drawCircle(const Offset(338, 186), 112, fb);
        for (var i = 0; i < 4; i++) {
          canvas.drawRect(
            Rect.fromLTWH(
              i.isOdd ? 96 : 0,
              352 + i * 44.0,
              i.isOdd ? 416 : 380,
              22,
            ),
            fb,
          );
        }
      case 'dots':
        for (var r = 0; r < 4; r++) {
          for (var col = 0; col < 4; col++) {
            final x = 88 + col * 112 + (r.isOdd ? 56 : 0);
            if (x > 470) continue;
            final centre = Offset(x.toDouble(), 88 + r * 112.0);
            if (r == 1 && col == 2) {
              canvas.drawCircle(
                centre,
                34,
                Paint()
                  ..color = Color(b)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 12,
              );
            } else {
              canvas.drawCircle(centre, 40, fb);
            }
          }
        }
      case 'diag':
        canvas
          ..save()
          ..translate(256, 256)
          ..rotate(32 * math.pi / 180)
          ..translate(-256, -256);
        for (var i = 0; i < 5; i++) {
          canvas.drawRect(Rect.fromLTWH(-200 + i * 150.0, -120, 64, 800), fb);
        }
        canvas
          ..restore()
          ..drawCircle(const Offset(150, 372), 74, fa)
          ..drawCircle(const Offset(150, 372), 40, fb);
      case 'halves':
        canvas
          ..drawArc(
            const Rect.fromLTWH(76, 106, 300, 300),
            math.pi,
            math.pi,
            true,
            fb,
          )
          ..drawArc(
            const Rect.fromLTWH(136, 106, 300, 300),
            0,
            math.pi,
            true,
            Paint()..color = Color(b).withValues(alpha: 0.55),
          )
          ..drawRect(const Rect.fromLTWH(76, 250, 360, 12), fa);
      case 'checker':
        for (var r = 0; r < 4; r++) {
          for (var col = -1; col < 4; col++) {
            if ((r + col) % 2 == 0) {
              canvas.drawRect(
                Rect.fromLTWH(
                  col * 128.0 + (r.isOdd ? 32 : 0),
                  r * 128.0,
                  128,
                  128,
                ),
                fb,
              );
            }
          }
        }
      case 'arcs':
        for (final (i, radius) in const [420.0, 330.0, 240.0, 150.0].indexed) {
          canvas.drawCircle(const Offset(0, 512), radius, i.isOdd ? fa : fb);
        }
        canvas.drawCircle(const Offset(398, 118), 42, fb);
      case 'bars':
        for (final (x, h) in const [
          (56.0, 250.0),
          (136.0, 400.0),
          (216.0, 170.0),
          (296.0, 330.0),
          (376.0, 90.0),
        ]) {
          canvas.drawRect(Rect.fromLTWH(x, 512 - h - 56, 56, h), fb);
        }
        canvas.drawRect(const Rect.fromLTWH(56, 56, 176, 20), fb);
      case 'crescent':
        canvas
          ..drawCircle(const Offset(256, 256), 150, fb)
          ..drawCircle(const Offset(318, 214), 132, fa)
          ..drawCircle(const Offset(398, 392), 16, fb);
      case 'horizon':
        canvas
          ..drawRect(const Rect.fromLTWH(0, 300, 512, 212), fb)
          ..drawArc(
            const Rect.fromLTWH(146, 190, 220, 220),
            math.pi,
            math.pi,
            true,
            fb,
          );
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(
            Rect.fromLTWH(186 - i * 40.0, 336 + i * 44.0, 140 + i * 80.0, 14),
            fa,
          );
        }
      case 'heart':
        canvas.drawPath(
          Path()
            ..moveTo(256, 396)
            ..cubicTo(120, 300, 96, 220, 150, 170)
            ..cubicTo(196, 128, 240, 150, 256, 186)
            ..cubicTo(272, 150, 316, 128, 362, 170)
            ..cubicTo(416, 220, 392, 300, 256, 396)
            ..close(),
          fb,
        );
      case 'person':
        canvas
          ..drawCircle(const Offset(256, 200), 92, fb)
          ..drawArc(
            const Rect.fromLTWH(76, 332, 360, 360),
            math.pi,
            math.pi,
            true,
            fb,
          );
      case 'waves':
        final stroke = Paint()
          ..color = Color(b)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 5; i++) {
          final y = 130 + i * 70.0;
          canvas.drawPath(
            Path()
              ..moveTo(-20, y)
              ..quadraticBezierTo(76, y - 60, 172, y)
              ..quadraticBezierTo(268, y + 60, 364, y)
              ..quadraticBezierTo(460, y - 60, 556, y),
            stroke..strokeWidth = i == 2 ? 30 : 16,
          );
        }
      case 'rain':
        for (var r = 0; r < 6; r++) {
          for (var col = 0; col < 6; col++) {
            final x = 40 + col * 84.0 + (r.isOdd ? 42 : 0);
            final y = 36 + r * 82.0;
            canvas
              ..save()
              ..translate(47 + col * 84.0, 60 + r * 82.0)
              ..rotate(18 * math.pi / 180)
              ..translate(-(47 + col * 84.0), -(60 + r * 82.0))
              ..drawRRect(
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(x, y, 14, (r + col) % 3 == 0 ? 58 : 34),
                  const Radius.circular(7),
                ),
                fb,
              )
              ..restore();
          }
        }
    }
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(pixels, pixels);
    } finally {
      picture.dispose();
    }
  }

  /// Colours (a, b) and pattern of each sample sleeve (`data.js`).
  static const Map<String, (int, int, String)> _sleeves = {
    'lowtide': (0xFF0F4C5C, 0xFFF2D0A4, 'sun'),
    'lanterns': (0xFFE4572E, 0xFFF7EBD5, 'dots'),
    'nightbus': (0xFF2B3FD6, 0xFFFFB8D1, 'diag'),
    'summer': (0xFFE3A72F, 0xFF1D2A5B, 'halves'),
    'kitchen': (0xFF1F5B3A, 0xFFF6E27F, 'checker'),
    'velvet': (0xFF6B1E2E, 0xFFF3B6B6, 'waves'),
    'tinroof': (0xFF3A4A54, 0xFFBEE9D7, 'rain'),
    'smallhours': (0xFF1A1A1A, 0xFFC7B6FF, 'crescent'),
    'marine': (0xFF0B3954, 0xFFFF8C7A, 'horizon'),
    'mix-monday': (0xFFF3B6B6, 0xFF14213D, 'arcs'),
    'mix-rain': (0xFFBEE9D7, 0xFF0F4C5C, 'rain'),
    'mix-late': (0xFFC7B6FF, 0xFF1A1A1A, 'bars'),
    'mix-drive': (0xFFFCA311, 0xFF5B2A6E, 'diag'),
    'liked': (0xFFF2C14E, 0xFF1B1505, 'heart'),
    'art-mira': (0xFFF2D0A4, 0xFF0F4C5C, 'person'),
    'art-juno': (0xFFFFB8D1, 0xFF2B3FD6, 'person'),
    'art-brass': (0xFF1D2A5B, 0xFFE3A72F, 'person'),
    'art-asha': (0xFFF6E27F, 0xFF1F5B3A, 'person'),
  };

  @override
  bool operator ==(Object other) =>
      other is SampleSleeve && other.id == id && other.pixels == pixels;

  @override
  int get hashCode => Object.hash(id, pixels);
}
