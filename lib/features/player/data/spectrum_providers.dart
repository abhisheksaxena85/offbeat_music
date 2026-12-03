import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../library/data/library_providers.dart';
import '../../library/domain/media_id.dart';
import '../domain/spectrum.dart';
import 'channel_spectrum_source.dart';
import 'playback_providers.dart';
import 'spectrum_cache.dart';
import 'spectrum_scheduler.dart';

part 'spectrum_providers.g.dart';

// The visualizer's spectra (WI-059, ADR-011): made by the Kotlin plugin
// from the file, for the playing song first and the next one after, and
// kept on the phone. They are made only while something watches
// [spectrumSchedulingProvider] or [trackSpectrumProvider] (the visualizer,
// WI-060), so songs are not decoded in full for a screen nobody opens.

@Riverpod(keepAlive: true)
SpectrumSource spectrumSource(Ref ref) => ChannelSpectrumSource();

@Riverpod(keepAlive: true)
Future<SpectrumCache> spectrumCache(Ref ref) => SpectrumCache.inAppSupport();

@Riverpod(keepAlive: true)
SpectrumScheduler spectrumScheduler(Ref ref) {
  final tracks = ref.watch(trackRepositoryProvider);
  final scheduler = SpectrumScheduler(
    source: ref.watch(spectrumSourceProvider),
    cache: ref.watch(spectrumCacheProvider.future),
    track: (id) async {
      final track = await tracks.byId(id);
      if (track == null) return null;
      return (uri: Uri.parse(track.uri), modified: track.dateModified);
    },
  );
  ref.onDispose(scheduler.dispose);
  return scheduler;
}

/// The songs whose spectra are wanted, first first: the playing one, then
/// the one that plays next.
@riverpod
List<MediaId> spectrumWantedIds(Ref ref) {
  final current = ref.watch(currentTrackProvider.select((item) => item?.id));
  final next = ref.watch(
    upNextProvider.select((entries) => entries.firstOrNull?.item.id),
  );
  return [
    for (final raw in [current, next])
      if (raw != null) ?MediaId.tryParse(raw),
  ];
}

/// Keeps [spectrumWantedIdsProvider]'s spectra being made while watched:
/// a skipped song's is cancelled, the new one's starts; when nothing
/// watches it any more, everything stops.
@riverpod
class SpectrumScheduling extends _$SpectrumScheduling {
  @override
  List<MediaId> build() {
    final scheduler = ref.watch(spectrumSchedulerProvider);
    ref.listen(spectrumWantedIdsProvider, (_, ids) {
      state = ids;
      scheduler.want(ids);
    });
    ref.onDispose(() => scheduler.want(const []));
    final ids = ref.read(spectrumWantedIdsProvider);
    scheduler.want(ids);
    return ids;
  }
}

/// [trackId]'s spectrum: from the cache, else once made (the playing and
/// the next song). Null when it cannot be made or the song is neither
/// playing nor next (the visualizer shows the waveform meanwhile,
/// ADR-011).
@riverpod
Future<Spectrum?> trackSpectrum(Ref ref, MediaId trackId) {
  ref.listen(spectrumSchedulingProvider, (_, _) {});
  return ref.watch(spectrumSchedulerProvider).spectrumOf(trackId);
}
