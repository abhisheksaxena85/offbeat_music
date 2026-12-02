import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../design/accent/accent_palette.dart';
import '../../player/data/accent_providers.dart';
import '../../player/data/playback_providers.dart';
import '../../player/domain/playback_progress.dart';
import '../../settings/data/settings_providers.dart';
import '../../settings/domain/settings_values.dart';
import '../domain/widget_snapshot.dart';
import 'home_widget_bridge.dart';
import 'widget_store.dart';
import 'widget_thumbnails.dart';

part 'widget_providers.g.dart';

// The home-screen widgets' data bridge (WI-050, S-71):
//
//   homeWidgetSnapshotProvider  what the widgets show, from the player's
//                               providers (track, play / pause, progress,
//                               accent, mode, up next);
//   homeWidgetSyncProvider      writes each new snapshot through
//                               HomeWidgetBridge. Start-up reads it once the
//                               last session is restored (paused), so the
//                               widgets show that session after a restart.

/// How often the wide widget's progress bar moves while a song plays in
/// Studio mode (a widget cannot animate on its own; each move is one
/// write and one redraw).
const widgetProgressTick = Duration(seconds: 10);

/// Where the widgets' data is written; tests override it.
@Riverpod(keepAlive: true)
HomeWidgetStore homeWidgetStore(Ref ref) => const PackageHomeWidgetStore();

/// Artwork thumbnails for the widgets, in `<app support>/widgets`; tests
/// override it.
@Riverpod(keepAlive: true)
WidgetThumbnails widgetThumbnails(Ref ref) => FileWidgetThumbnails(
  () async => Directory(
    '${(await getApplicationSupportDirectory()).path}'
    '${Platform.pathSeparator}widgets',
  ),
);

/// This process's id ([WidgetKeys.processId]); tests override it.
@Riverpod(keepAlive: true)
int widgetProcessId(Ref ref) => pid;

/// What the widgets show now ([WidgetSnapshot]).
///
/// The song, artist and artwork of the current item ("Nothing playing"
/// when none), play / pause, the accent palette (WI-016; the fixed colour
/// when chosen), the mode, and in Studio the progress (moving every
/// [widgetProgressTick] while playing) and the next three songs in play
/// order. Notifies only when something shown changes.
@Riverpod(keepAlive: true)
WidgetSnapshot homeWidgetSnapshot(Ref ref) {
  final item = ref.watch(currentTrackProvider);
  final status = ref.watch(playbackStatusProvider);
  final palette =
      ref.watch(accentPaletteProvider).value ?? AccentPalette.fallback;
  final studio = ref.watch(appModeSettingProvider) == AppMode.studio;

  double? progress;
  var upNext = const <WidgetTrack>[];
  if (studio && item != null) {
    final state = ref.watch(handlerPlaybackStateProvider);
    final clock = ref.watch(playbackClockProvider);
    final duration = item.duration;
    final advancing =
        state.playing && state.processingState == AudioProcessingState.ready;
    if (duration != null && duration > Duration.zero) {
      final position = PlaybackProgress.estimate(
        updatePosition: state.updatePosition,
        updateTime: state.updateTime,
        now: clock.now(),
        advancing: advancing,
        speed: state.speed,
        duration: duration,
      );
      progress = position.inMicroseconds / duration.inMicroseconds;
      if (advancing) {
        final timer = clock.periodic(
          widgetProgressTick,
          (_) => ref.invalidateSelf(),
        );
        ref.onDispose(timer.cancel);
      }
    }
    upNext = [
      for (final entry
          in ref.watch(upNextProvider).take(WidgetSnapshot.maxUpNext))
        _trackOf(entry.item),
    ];
  }

  return WidgetSnapshot(
    track: item == null ? null : _trackOf(item),
    playing: status.showsPause,
    progress: progress,
    accent: palette.accentDark.toARGB32(),
    accentLight: palette.accentLight.toARGB32(),
    onAccent: palette.onAccent.toARGB32(),
    studio: studio,
    upNext: upNext,
  );
}

WidgetTrack _trackOf(MediaItem item) {
  final artwork = item.artUri;
  return WidgetTrack(
    title: item.title,
    artist: item.artist ?? '',
    artwork: artwork != null && artwork.scheme == 'file' ? artwork : null,
  );
}

/// Keeps the widgets up to date: writes [homeWidgetSnapshotProvider] now
/// and on every change ([HomeWidgetBridge]). Start-up reads it once; it
/// then runs for the life of the app.
@Riverpod(keepAlive: true)
HomeWidgetBridge homeWidgetSync(Ref ref) {
  final bridge = HomeWidgetBridge(
    store: ref.watch(homeWidgetStoreProvider),
    thumbnails: ref.watch(widgetThumbnailsProvider),
    processId: ref.watch(widgetProcessIdProvider),
  );
  // Through the container, not `ref.listen`: Riverpod pauses a provider's
  // own listeners while nothing listens to it, and after S-01 nothing
  // listens to start-up's `appReady` (as `equalizerSyncProvider`, WI-041).
  final subscription = ref.container.listen<WidgetSnapshot>(
    homeWidgetSnapshotProvider,
    (_, snapshot) => bridge.show(snapshot),
    fireImmediately: true,
  );
  ref.onDispose(subscription.close);
  return bridge;
}
