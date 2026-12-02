import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/settings_providers.dart';
import '../studio/studio_playback_settings_view.dart';
import 'settings_page.dart' show storeSetting;

/// Playback settings (S-51, Studio; WI-042, WI-043): reads crossfade (on /
/// off and length, as one slider: 0 = off), gapless, normalise volume,
/// speed and the two interruption settings and stores each change at
/// once; playback follows (`playbackSettingsSyncProvider`; the handler
/// reads the interruption settings on each interruption). Simple has no
/// S-51: its three switches are on Settings (the route sends it there,
/// WI-027).
class PlaybackSettingsPage extends ConsumerWidget {
  const PlaybackSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = PlaybackSettingsValues(
      crossfadeSeconds: ref.watch(crossfadeEnabledSettingProvider)
          ? ref.watch(crossfadeSecondsSettingProvider)
          : 0,
      gapless: ref.watch(gaplessSettingProvider),
      normaliseVolume: ref.watch(normaliseVolumeSettingProvider),
      speed: ref.watch(playbackSpeedSettingProvider),
      resumeAfterCall: ref.watch(resumeAfterCallSettingProvider),
      pauseOnHeadphonesDisconnect: ref.watch(
        pauseOnHeadphonesDisconnectSettingProvider,
      ),
    );
    final actions = PlaybackSettingsActions(
      onBack: () => context.pop(),
      // Off keeps the length, so turning crossfade on again restores it.
      onCrossfade: (seconds) => storeSetting(() async {
        if (seconds > 0) {
          await ref.read(crossfadeSecondsSettingProvider.notifier).set(seconds);
        }
        await ref
            .read(crossfadeEnabledSettingProvider.notifier)
            .set(seconds > 0);
      }),
      onGapless: (v) =>
          storeSetting(() => ref.read(gaplessSettingProvider.notifier).set(v)),
      onNormaliseVolume: (v) => storeSetting(
        () => ref.read(normaliseVolumeSettingProvider.notifier).set(v),
      ),
      onSpeed: (v) => storeSetting(
        () => ref.read(playbackSpeedSettingProvider.notifier).set(v),
      ),
      onResumeAfterCall: (v) => storeSetting(
        () => ref.read(resumeAfterCallSettingProvider.notifier).set(v),
      ),
      onPauseOnHeadphonesDisconnect: (v) => storeSetting(
        () => ref
            .read(pauseOnHeadphonesDisconnectSettingProvider.notifier)
            .set(v),
      ),
    );
    return StudioPlaybackSettingsView(values: values, actions: actions);
  }
}
