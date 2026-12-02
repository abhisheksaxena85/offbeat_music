import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Square PNG thumbnails of artwork for the widgets (WI-050): the widgets
/// draw in the launcher's process, which cannot open the app's files, so
/// the widget provider (in the app's process) reads a small file and hands
/// the launcher a bitmap. Tests use a fake.
abstract interface class WidgetThumbnails {
  /// The path of a square thumbnail of [artwork] (a local `file:` URI),
  /// [size] px a side (smaller when the artwork is smaller), cropped to its
  /// centre; null when it cannot be made (not a local file, unreadable, not
  /// an image).
  Future<String?> thumbnail(Uri artwork, int size);

  /// Deletes every thumbnail except [paths] (the ones the widgets show).
  Future<void> keepOnly(Set<String> paths);
}

/// [WidgetThumbnails] as PNG files in one folder (`<app support>/widgets`),
/// named by a hash of the artwork's URI and the size, so each is made once.
final class FileWidgetThumbnails implements WidgetThumbnails {
  FileWidgetThumbnails(this._directory);

  final Future<Directory> Function() _directory;
  Future<Directory>? _folder;

  Future<Directory> get _dir => _folder ??= () async {
    final dir = await _directory();
    await dir.create(recursive: true);
    return dir;
  }();

  @override
  Future<String?> thumbnail(Uri artwork, int size) async {
    if (artwork.scheme != 'file') return null;
    try {
      final dir = await _dir;
      final name = '${_hash(artwork.toString())}-$size.png';
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      if (await file.exists()) return file.path;
      final bytes = await File.fromUri(artwork).readAsBytes();
      final png = await squarePng(bytes, size);
      if (png == null) return null;
      // Written aside, then renamed: a widget never reads half a file.
      final part = File('${file.path}.part');
      await part.writeAsBytes(png, flush: true);
      await part.rename(file.path);
      return file.path;
    } on Exception catch (error) {
      debugPrint('Offbeat widgets: no thumbnail for $artwork: $error');
      return null;
    }
  }

  @override
  Future<void> keepOnly(Set<String> paths) async {
    try {
      final dir = await _dir;
      await for (final entity in dir.list()) {
        if (entity is File && !paths.contains(entity.path)) {
          await entity.delete();
        }
      }
    } on Exception catch (error) {
      debugPrint('Offbeat widgets: old thumbnails not removed: $error');
    }
  }

  /// FNV-1a (64 bit) of [text], in hex: stable across runs, unlike
  /// `String.hashCode`.
  static String _hash(String text) {
    var hash = 0xcbf29ce484222325;
    for (final unit in text.codeUnits) {
      hash ^= unit;
      hash *= 0x100000001b3;
    }
    return hash.toUnsigned(64).toRadixString(16).padLeft(16, '0');
  }
}

/// [encoded] (any image format Flutter decodes) scaled so its short side is
/// [size] px (never enlarged), cropped to the centre square and encoded as
/// PNG; null when it is not an image.
@visibleForTesting
Future<Uint8List?> squarePng(Uint8List encoded, int size) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(encoded);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? decoded;
  ui.Image? square;
  try {
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
    } on Exception {
      return null;
    }
    final width = descriptor.width;
    final height = descriptor.height;
    if (width <= 0 || height <= 0) return null;
    final side = math.min(size, math.min(width, height));
    final scale = side / math.min(width, height);
    codec = await descriptor.instantiateCodec(
      targetWidth: math.max(side, (width * scale).round()),
      targetHeight: math.max(side, (height * scale).round()),
    );
    decoded = (await codec.getNextFrame()).image;
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImage(
      decoded,
      ui.Offset(-(decoded.width - side) / 2, -(decoded.height - side) / 2),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    square = await picture.toImage(side, side);
    picture.dispose();
    final data = await square.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    square?.dispose();
    decoded?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}
