import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Test artwork, generated in code (no fixtures): straight RGBA bytes,
/// [size] × [size] pixels.

const int _size = 64;

int _byte(double unit) => (unit * 255).round().clamp(0, 255);

Uint8List _image(ui.Color Function(int x, int y) pixel, {int size = _size}) {
  final out = Uint8List(size * size * 4);
  var i = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final c = pixel(x, y);
      out[i++] = _byte(c.r);
      out[i++] = _byte(c.g);
      out[i++] = _byte(c.b);
      out[i++] = _byte(c.a);
    }
  }
  return out;
}

/// One colour everywhere.
Uint8List solid(ui.Color c, {int size = _size}) =>
    _image((_, _) => c, size: size);

/// Left-to-right blend from [a] to [b].
Uint8List gradient(ui.Color a, ui.Color b, {int size = _size}) =>
    _image((x, _) => ui.Color.lerp(a, b, x / (size - 1))!, size: size);

/// [a] on the top 55 %, [b] below: a stand-in for the two-colour sample
/// sleeves of `design-direction.md` §2.3.
Uint8List twoColour(ui.Color a, ui.Color b, {int size = _size}) =>
    _image((_, y) => y < size * 0.55 ? a : b, size: size);

/// [base] with [spot] on roughly [share] of the pixels.
Uint8List speck(
  ui.Color base,
  ui.Color spot, {
  required double share,
  int size = _size,
}) {
  final spots = (size * size * share).round();
  return _image((x, y) => y * size + x < spots ? spot : base, size: size);
}

/// Random greys; [tint] adds a fixed offset (0–255 scale) per channel.
Uint8List greyNoise({
  required int seed,
  (int, int, int) tint = (0, 0, 0),
  int size = _size,
}) {
  final rnd = math.Random(seed);
  final (dr, dg, db) = tint;
  return _image((_, _) {
    final v = 40 + rnd.nextInt(176);
    return ui.Color.fromARGB(
      0xFF,
      (v + dr).clamp(0, 255),
      (v + dg).clamp(0, 255),
      (v + db).clamp(0, 255),
    );
  }, size: size);
}

/// Random colours of every hue.
Uint8List colourNoise({required int seed, int size = _size}) {
  final rnd = math.Random(seed);
  return _image(
    (_, _) => ui.Color.fromARGB(
      0xFF,
      rnd.nextInt(256),
      rnd.nextInt(256),
      rnd.nextInt(256),
    ),
    size: size,
  );
}

/// PNG bytes of a [width] × [height] image drawn by [paint]. Needs the
/// engine: call inside `tester.runAsync` in widget tests.
Future<Uint8List> png(
  int width,
  int height,
  void Function(ui.Canvas canvas, ui.Size size) paint,
) async {
  final recorder = ui.PictureRecorder();
  final size = ui.Size(width.toDouble(), height.toDouble());
  paint(ui.Canvas(recorder), size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// Paints [a] on the top 55 % and [b] below.
void Function(ui.Canvas, ui.Size) twoColourPainter(ui.Color a, ui.Color b) {
  return (canvas, size) {
    final split = size.height * 0.55;
    canvas
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, size.width, split),
        ui.Paint()..color = a,
      )
      ..drawRect(
        ui.Rect.fromLTWH(0, split, size.width, size.height - split),
        ui.Paint()..color = b,
      );
  };
}
