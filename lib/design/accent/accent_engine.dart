import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'accent_extractor.dart';
import 'accent_palette.dart';

/// Decodes encoded artwork (PNG, JPEG, …) to straight RGBA bytes, already
/// scaled down. Throws an [Exception] when the bytes are not an image.
typedef ArtworkDecoder = Future<Uint8List> Function(Uint8List encoded);

/// Turns straight RGBA bytes into a palette.
typedef PaletteComputer = Future<AccentPalette> Function(Uint8List rgba);

/// Computes the [AccentPalette] of a track's artwork off the UI thread and
/// caches it per album (ADR-007, `design-direction.md` §2.2).
///
/// 1. The engine decodes the artwork on its own threads, scaled down to at
///    most [maxDimension] px a side ([decodeArtwork]); the UI isolate only
///    awaits it.
/// 2. Quantising, scoring and the tone rules run in a short-lived background
///    isolate ([computePaletteInIsolate]).
/// 3. The result is cached by album key (least recently used dropped first,
///    [capacity] albums). Concurrent requests for one album share one
///    computation.
///
/// Missing, empty or undecodable artwork gives [AccentPalette.fallback].
class AccentEngine {
  AccentEngine({
    this.capacity = 200,
    this._decode = decodeArtwork,
    this._compute = computePaletteInIsolate,
  }) : assert(capacity > 0);

  /// Longest side, in pixels, the artwork is decoded at before extraction
  /// (as `ColorScheme.fromImageProvider`). Scaling keeps colour proportions.
  static const int maxDimension = 112;

  /// Albums kept in the cache.
  final int capacity;

  final ArtworkDecoder _decode;
  final PaletteComputer _compute;
  // Map literals keep insertion order: the first key is the least recent.
  final _cache = <String, Future<AccentPalette>>{};

  /// The palette of [albumKey]'s [artwork]. Cached: the artwork of an album
  /// already in the cache is not read again, so pass the same key only for
  /// the same artwork.
  Future<AccentPalette> paletteFor(String albumKey, Uint8List? artwork) {
    final cached = _cache.remove(albumKey);
    if (cached != null) {
      _cache[albumKey] = cached; // most recently used
      return cached;
    }
    final future = _paletteOf(artwork);
    _cache[albumKey] = future;
    if (_cache.length > capacity) _cache.remove(_cache.keys.first);
    // An unexpected failure must not stay cached: the next request retries.
    unawaited(
      future.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_cache[albumKey], future)) _cache.remove(albumKey);
        },
      ),
    );
    return future;
  }

  /// Whether [albumKey] has a palette (or one being computed) in the cache.
  bool isCached(String albumKey) => _cache.containsKey(albumKey);

  /// Empties the cache.
  void clear() => _cache.clear();

  Future<AccentPalette> _paletteOf(Uint8List? artwork) async {
    if (artwork == null || artwork.isEmpty) return AccentPalette.fallback;
    final Uint8List rgba;
    try {
      rgba = await _decode(artwork);
    } on Exception {
      // Not an image (or a format the platform cannot decode): no colour to
      // take, so the artwork counts as grey.
      return AccentPalette.fallback;
    }
    return _compute(rgba);
  }
}

/// Default [PaletteComputer]: [paletteFromRgba] in a background isolate.
Future<AccentPalette> computePaletteInIsolate(Uint8List rgba) {
  return Isolate.run(() => paletteFromRgba(rgba), debugName: 'accent');
}

/// Default [ArtworkDecoder]: decodes with the engine's codecs, scaled down so
/// the longest side is at most [AccentEngine.maxDimension] (never scaled up),
/// and returns straight RGBA bytes.
Future<Uint8List> decodeArtwork(Uint8List encoded) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(encoded);
  ui.ImageDescriptor? descriptor;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final (width, height) = _targetSize(descriptor.width, descriptor.height);
    final codec = await descriptor.instantiateCodec(
      targetWidth: width,
      targetHeight: height,
    );
    try {
      final frame = await codec.getNextFrame();
      final image = frame.image;
      try {
        final data = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        if (data == null) {
          throw const FormatException('Artwork could not be read as pixels');
        }
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  } finally {
    descriptor?.dispose();
    buffer.dispose();
  }
}

(int, int) _targetSize(int width, int height) {
  const max = AccentEngine.maxDimension;
  final longest = math.max(width, height);
  if (longest <= max) return (width, height);
  final scale = max / longest;
  return (
    math.max(1, (width * scale).round()),
    math.max(1, (height * scale).round()),
  );
}
