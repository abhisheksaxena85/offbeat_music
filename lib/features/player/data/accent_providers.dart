import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../design/accent/accent_engine.dart';
import '../../../design/accent/accent_palette.dart';
import '../../settings/data/settings_providers.dart';
import '../../settings/domain/settings_values.dart';
import 'media_items.dart';
import 'playback_providers.dart';

part 'accent_providers.g.dart';

/// Reads the encoded artwork at a local URI; null when it cannot be read.
typedef ArtworkReader = Future<Uint8List?> Function(Uri artwork);

/// The app's [ArtworkReader]: `file:` URIs only (the app makes no network
/// calls); a missing or unreadable file gives null.
Future<Uint8List?> readLocalArtwork(Uri artwork) async {
  if (artwork.scheme != 'file') return null;
  try {
    return await File.fromUri(artwork).readAsBytes();
  } on FileSystemException {
    return null;
  }
}

/// The accent engine (WI-016): one for the app, so its per-album cache is
/// shared.
@Riverpod(keepAlive: true)
AccentEngine accentEngine(Ref ref) => AccentEngine();

@Riverpod(keepAlive: true)
ArtworkReader artworkReader(Ref ref) => readLocalArtwork;

/// The accent palette of the current track's artwork (WI-016, ADR-007,
/// `design-direction.md` §2.2).
///
/// - Follows the current track; moving to another track with the same
///   artwork (the same album) does not even rebuild it.
/// - Cached per album in [accentEngineProvider] (by
///   `OffbeatMediaItems.artworkOf`): an album's artwork file is read and its
///   palette computed once; coming back to the album reuses it.
/// - Nothing playing, no artwork, or grey artwork: [AccentPalette.fallback]
///   (Brass). Artwork that cannot be read gives the fallback too, without
///   caching it (the file may appear after a scan).
/// - While the next palette is computed, the provider keeps the previous
///   one as its value (`AsyncValue.value`), so the accent cross-fades from
///   it (`AnimatedAccent`); read it as `.value ?? AccentPalette.fallback`.
///
/// With "One fixed colour" chosen (S-61, WI-039), the chosen swatch's
/// palette instead ([FixedAccent.palette]), whatever plays; changing either
/// setting changes the accent at once (both shells and Now Playing read
/// this provider).
@Riverpod(keepAlive: true)
Future<AccentPalette> accentPalette(Ref ref) async {
  if (ref.watch(accentSourceSettingProvider) == AccentSource.fixed) {
    return ref.watch(fixedAccentSettingProvider).palette;
  }
  final artwork = ref.watch(
    currentTrackProvider.select(OffbeatMediaItems.artworkOf),
  );
  if (artwork == null) return AccentPalette.fallback;
  final engine = ref.watch(accentEngineProvider);
  if (engine.isCached(artwork.id)) return engine.paletteFor(artwork.id, null);
  final bytes = await ref.watch(artworkReaderProvider)(artwork.uri);
  if (bytes == null || bytes.isEmpty) return AccentPalette.fallback;
  return engine.paletteFor(artwork.id, bytes);
}
