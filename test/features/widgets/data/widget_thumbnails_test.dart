// Widget artwork thumbnails (WI-050): square, centre-cropped PNGs, made
// once per artwork and size, old ones removed. Images are drawn in the
// test (no real artwork).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/widgets/data/widget_thumbnails.dart';

/// A [width] × [height] PNG: left half red, right half blue.
Future<Uint8List> twoColourPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, width / 2, height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  canvas.drawRect(
    ui.Rect.fromLTWH(width / 2, 0, width / 2, height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF0000FF),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

/// The decoded image's size and the RGBA of the pixel at ([x], [y]).
Future<({int width, int height, int Function(int x, int y) pixel})> decode(
  Uint8List png,
) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final data = (await image.toByteData())!;
  final width = image.width;
  final result = (
    width: width,
    height: image.height,
    pixel: (int x, int y) => data.getUint32((y * width + x) * 4),
  );
  image.dispose();
  codec.dispose();
  return result;
}

const red = 0xFF0000FF; // RGBA
const blue = 0x0000FFFF;

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('offbeat_widget_thumbs');
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  group('squarePng', () {
    testWidgets('scales the short side to the size and crops the centre', (
      tester,
    ) async {
      await tester.runAsync(() async {
        // 300 × 200 → 150 × 100, centre 100: x 25–125 of 150, so the red
        // half ends at 50 of 100.
        final png = (await squarePng(await twoColourPng(300, 200), 100))!;
        final image = await decode(png);
        expect((image.width, image.height), (100, 100));
        expect(image.pixel(5, 50), red);
        expect(image.pixel(40, 50), red);
        expect(image.pixel(60, 50), blue);
        expect(image.pixel(95, 50), blue);
      });
    });

    testWidgets('never enlarges a smaller picture', (tester) async {
      await tester.runAsync(() async {
        final png = (await squarePng(await twoColourPng(80, 60), 432))!;
        final image = await decode(png);
        expect((image.width, image.height), (60, 60));
      });
    });

    testWidgets('gives null for bytes that are not an image', (tester) async {
      await tester.runAsync(() async {
        expect(await squarePng(Uint8List.fromList([1, 2, 3, 4]), 100), isNull);
      });
    });
  });

  group('FileWidgetThumbnails', () {
    late FileWidgetThumbnails thumbnails;
    late Directory folder;

    setUp(() {
      folder = Directory('${temp.path}/widgets');
      thumbnails = FileWidgetThumbnails(() async => folder);
    });

    Future<File> artwork(String name, int w, int h) async {
      final file = File('${temp.path}/$name');
      await file.writeAsBytes(await twoColourPng(w, h));
      return file;
    }

    testWidgets('writes a square PNG in its folder, made once', (tester) async {
      await tester.runAsync(() async {
        final source = await artwork('cover.png', 300, 300);
        final path = (await thumbnails.thumbnail(source.uri, 120))!;
        expect(File(path).parent.path, folder.path);
        expect(path, endsWith('-120.png'));
        final image = await decode(await File(path).readAsBytes());
        expect((image.width, image.height), (120, 120));

        // The second time it is not read again: the file stays as made.
        await source.delete();
        expect(await thumbnails.thumbnail(source.uri, 120), path);
        // Another size is another file.
        expect(await thumbnails.thumbnail(source.uri, 60), isNull);
      });
    });

    testWidgets('the same artwork gets the same name in a new run', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final source = await artwork('cover.png', 64, 64);
        final first = await thumbnails.thumbnail(source.uri, 64);
        final again = await FileWidgetThumbnails(() async => folder)
            .thumbnail(source.uri, 64);
        expect(again, first);
      });
    });

    testWidgets('no thumbnail for missing, non-image or non-local artwork', (
      tester,
    ) async {
      await tester.runAsync(() async {
        expect(
          await thumbnails.thumbnail(Uri.file('${temp.path}/gone.jpg'), 64),
          isNull,
        );
        final text = File('${temp.path}/notes.txt');
        await text.writeAsString('not a picture');
        expect(await thumbnails.thumbnail(text.uri, 64), isNull);
        expect(
          await thumbnails.thumbnail(Uri.parse('https://x.test/a.jpg'), 64),
          isNull,
        );
        expect(
          await thumbnails.thumbnail(
            Uri.parse('content://media/external/audio/albumart/1'),
            64,
          ),
          isNull,
        );
      });
    });

    testWidgets('keepOnly deletes every other thumbnail', (tester) async {
      await tester.runAsync(() async {
        final a = await artwork('a.png', 64, 64);
        final b = await artwork('b.png', 64, 64);
        final keep = (await thumbnails.thumbnail(a.uri, 64))!;
        final drop = (await thumbnails.thumbnail(b.uri, 64))!;

        await thumbnails.keepOnly({keep});
        expect(File(keep).existsSync(), isTrue);
        expect(File(drop).existsSync(), isFalse);
      });
    });
  });
}
