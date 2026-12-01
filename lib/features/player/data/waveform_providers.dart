import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../library/data/library_providers.dart';
import '../../library/domain/media_id.dart';
import '../domain/waveform.dart';
import 'channel_waveform_source.dart';
import 'waveform_cache.dart';

part 'waveform_providers.g.dart';

// Studio's waveform seek (WI-036): a track's waveform made once in the
// background (the Kotlin plugin decodes it on its own thread) and kept on
// the phone; the seek shows the plain bar until it is ready.

@Riverpod(keepAlive: true)
WaveformSource waveformSource(Ref ref) => ChannelWaveformSource();

@Riverpod(keepAlive: true)
Future<WaveformCache> waveformCache(Ref ref) => WaveformCache.inAppSupport();

/// [trackId]'s waveform, [Waveforms.levelCount] levels scaled so the
/// loudest is 1: from the cache while the track's file is unchanged, else
/// made from the file (and then cached in the background). Null when the library does not have
/// the track or it cannot be decoded (the plain bar stays).
@riverpod
Future<List<double>?> trackWaveform(Ref ref, MediaId trackId) async {
  final tracks = ref.watch(trackRepositoryProvider);
  final source = ref.watch(waveformSourceProvider);
  final cacheFuture = ref.watch(waveformCacheProvider.future);
  final track = await tracks.byId(trackId);
  if (track == null) return null;
  WaveformCache? cache;
  try {
    cache = await cacheFuture;
    final cached = await cache.read(track.id.value, track.dateModified);
    if (cached != null && cached.length == Waveforms.levelCount) return cached;
  } on Object {
    cache = null;
  }
  final List<double> levels;
  try {
    levels = Waveforms.normalise(
      await source.levels(Uri.parse(track.uri), count: Waveforms.levelCount),
    );
  } on Object {
    return null;
  }
  // Shown at once; kept in the background (if that fails, it is made
  // again next time).
  if (cache != null) {
    unawaited(
      cache
          .write(track.id.value, track.dateModified, levels)
          .catchError((Object _) {}),
    );
  }
  return levels;
}
