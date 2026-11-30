import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:offbeat_music/design/accent/accent_palette.dart';
import 'package:offbeat_music/design/accent/animated_accent.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';

/// Fictional "Low Tide Radio" accent from the design's sample data (as the
/// WI-017 tests use).
const lowTide = AccentPalette(
  accentDark: Color(0xFFF2C9A0),
  accentLight: Color(0xFF7A4A12),
  glow: Color(0xFF0E2A30),
  dataTone: Color(0xFFC8925A),
  onAccent: Color(0xFF1B1505),
);

/// The dark or light theme with the Low Tide accent.
ThemeData accentTheme({bool dark = true}) =>
    themeWithAccent(dark ? OffbeatTheme.dark : OffbeatTheme.light, lowTide);

final Map<String, ThemeData> themes = {
  'dark': OffbeatTheme.dark,
  'light': OffbeatTheme.light,
};

/// Test artwork: a solid [colour] square, painted in code and delivered
/// synchronously (no fixtures, no codec).
@immutable
class TestImage extends ImageProvider<TestImage> {
  const TestImage(this.colour, {this.pixels = 64});

  final Color colour;
  final int pixels;

  @override
  Future<TestImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(TestImage key, ImageDecoderCallback decode) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(colour, BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(pixels, pixels);
    picture.dispose();
    return OneFrameImageStreamCompleter(
      SynchronousFuture(ImageInfo(image: image)),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TestImage && other.colour == colour && other.pixels == pixels;

  @override
  int get hashCode => Object.hash(colour, pixels);
}

/// Artwork that fails to load.
@immutable
class BrokenImage extends ImageProvider<BrokenImage> {
  const BrokenImage();

  @override
  Future<BrokenImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    BrokenImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    Future<ImageInfo>.error(StateError('broken test artwork')),
  );
}

/// Artwork that never finishes loading.
@immutable
class PendingImage extends ImageProvider<PendingImage> {
  const PendingImage();

  @override
  Future<PendingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    PendingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Completer<ImageInfo>().future);
}

/// A field of the private painter of the first [CustomPaint] below [of]
/// whose painter has that field, read dynamically.
T painterField<T>(Iterable<CustomPaint> paints, String field) {
  for (final p in paints) {
    final painter = p.painter;
    if (painter == null) continue;
    try {
      // ignore: avoid_dynamic_calls
      final value = switch (field) {
        'fraction' => (painter as dynamic).fraction,
        'active' => (painter as dynamic).active,
        'progress' => (painter as dynamic).progress,
        'played' => (painter as dynamic).played,
        'rest' => (painter as dynamic).rest,
        'track' => (painter as dynamic).track,
        'thumb' => (painter as dynamic).thumb,
        'color' => (painter as dynamic).color,
        'still' => (painter as dynamic).still,
        'bg' => (painter as dynamic).bg,
        'wash' => (painter as dynamic).wash,
        _ => throw ArgumentError(field),
      };
      return value as T;
    } on NoSuchMethodError {
      continue;
    }
  }
  throw StateError('no painter with "$field"');
}
