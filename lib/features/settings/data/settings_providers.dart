import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart' show ThemeMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/effect_settings.dart';
import '../domain/eq_settings.dart';
import '../domain/fixed_accent.dart';
import '../domain/settings_repository.dart';
import '../domain/settings_values.dart';

part 'settings_providers.g.dart';

/// The settings store.
///
/// Loading `shared_preferences` is asynchronous, so the app loads the store
/// once before the first frame (`SharedPreferencesSettingsRepository.load()`)
/// and overrides this provider with it; the settings below can then be read
/// synchronously (first-run redirects, theme). Tests override it the same way.
@Riverpod(keepAlive: true)
SettingsRepository settingsRepository(Ref ref) => throw StateError(
  'settingsRepositoryProvider was not overridden: load the store with '
  'SharedPreferencesSettingsRepository.load() and override the provider.',
);

/// Each setting below holds the stored value. `set` stores the new value
/// first and then updates the state, so listeners hear each change once and
/// only after it is stored; setting the current value again notifies no one.

/// The chosen mode; `null` until "Simple or Studio?" is answered.
@Riverpod(keepAlive: true)
class AppModeSetting extends _$AppModeSetting {
  @override
  AppMode? build() => ref.watch(settingsRepositoryProvider).appMode;

  Future<void> set(AppMode mode) async {
    await ref.read(settingsRepositoryProvider).setAppMode(mode);
    state = mode;
  }
}

/// Whether first run is finished.
@Riverpod(keepAlive: true)
class FirstRunCompleteSetting extends _$FirstRunCompleteSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).firstRunComplete;

  Future<void> set(bool complete) async {
    await ref.read(settingsRepositoryProvider).setFirstRunComplete(complete);
    state = complete;
  }
}

/// Theme: system, dark or light.
@Riverpod(keepAlive: true)
class ThemeModeSetting extends _$ThemeModeSetting {
  @override
  ThemeMode build() => ref.watch(settingsRepositoryProvider).themeMode;

  Future<void> set(ThemeMode mode) async {
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
    state = mode;
  }
}

/// Accent colour source: from the artwork or one fixed colour.
@Riverpod(keepAlive: true)
class AccentSourceSetting extends _$AccentSourceSetting {
  @override
  AccentSource build() => ref.watch(settingsRepositoryProvider).accentSource;

  Future<void> set(AccentSource source) async {
    await ref.read(settingsRepositoryProvider).setAccentSource(source);
    state = source;
  }
}

/// The swatch used when the accent source is "One fixed colour".
@Riverpod(keepAlive: true)
class FixedAccentSetting extends _$FixedAccentSetting {
  @override
  FixedAccent build() => ref.watch(settingsRepositoryProvider).fixedAccent;

  Future<void> set(FixedAccent accent) async {
    await ref.read(settingsRepositoryProvider).setFixedAccent(accent);
    state = accent;
  }
}

/// True black background.
@Riverpod(keepAlive: true)
class TrueBlackSetting extends _$TrueBlackSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).trueBlack;

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).setTrueBlack(enabled);
    state = enabled;
  }
}

/// Reduce motion (in-app switch on S-61).
@Riverpod(keepAlive: true)
class ReduceMotionSetting extends _$ReduceMotionSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).reduceMotion;

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).setReduceMotion(enabled);
    state = enabled;
  }
}

/// Sleeve corner style.
@Riverpod(keepAlive: true)
class SleeveCornersSetting extends _$SleeveCornersSetting {
  @override
  SleeveCorners build() => ref.watch(settingsRepositoryProvider).sleeveCorners;

  Future<void> set(SleeveCorners corners) async {
    await ref.read(settingsRepositoryProvider).setSleeveCorners(corners);
    state = corners;
  }
}

/// Crossfade between songs, on or off.
@Riverpod(keepAlive: true)
class CrossfadeEnabledSetting extends _$CrossfadeEnabledSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).crossfadeEnabled;

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).setCrossfadeEnabled(enabled);
    state = enabled;
  }
}

/// Crossfade length in seconds (1–12).
@Riverpod(keepAlive: true)
class CrossfadeSecondsSetting extends _$CrossfadeSecondsSetting {
  @override
  int build() => ref.watch(settingsRepositoryProvider).crossfadeSeconds;

  Future<void> set(int seconds) async {
    await ref.read(settingsRepositoryProvider).setCrossfadeSeconds(seconds);
    state = seconds;
  }
}

/// Gapless playback.
@Riverpod(keepAlive: true)
class GaplessSetting extends _$GaplessSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).gapless;

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).setGapless(enabled);
    state = enabled;
  }
}

/// Normalise volume.
@Riverpod(keepAlive: true)
class NormaliseVolumeSetting extends _$NormaliseVolumeSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).normaliseVolume;

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).setNormaliseVolume(enabled);
    state = enabled;
  }
}

/// Playback speed (1.0 = Normal).
@Riverpod(keepAlive: true)
class PlaybackSpeedSetting extends _$PlaybackSpeedSetting {
  @override
  double build() => ref.watch(settingsRepositoryProvider).playbackSpeed;

  Future<void> set(double speed) async {
    await ref.read(settingsRepositoryProvider).setPlaybackSpeed(speed);
    state = speed;
  }
}

/// Resume after a call.
@Riverpod(keepAlive: true)
class ResumeAfterCallSetting extends _$ResumeAfterCallSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).resumeAfterCall;

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).setResumeAfterCall(enabled);
    state = enabled;
  }
}

/// Pause when headphones disconnect.
@Riverpod(keepAlive: true)
class PauseOnHeadphonesDisconnectSetting
    extends _$PauseOnHeadphonesDisconnectSetting {
  @override
  bool build() =>
      ref.watch(settingsRepositoryProvider).pauseOnHeadphonesDisconnect;

  Future<void> set(bool enabled) async {
    await ref
        .read(settingsRepositoryProvider)
        .setPauseOnHeadphonesDisconnect(enabled);
    state = enabled;
  }
}

/// Equalizer state of one output route.
@Riverpod(keepAlive: true)
class EqSetting extends _$EqSetting {
  @override
  EqSettings build(String routeId) =>
      ref.watch(settingsRepositoryProvider).eqFor(routeId);

  Future<void> set(EqSettings eq) async {
    await ref.read(settingsRepositoryProvider).setEqFor(routeId, eq);
    state = eq;
  }
}

/// "Bass boost" and "Wider stereo" of one output route (WI-058).
@Riverpod(keepAlive: true)
class EffectSetting extends _$EffectSetting {
  @override
  EffectSettings build(String routeId) =>
      ref.watch(settingsRepositoryProvider).effectsFor(routeId);

  Future<void> set(EffectSettings effects) async {
    await ref.read(settingsRepositoryProvider).setEffectsFor(routeId, effects);
    state = effects;
  }
}

/// Sleep timer "Custom" length in minutes.
@Riverpod(keepAlive: true)
class SleepTimerCustomMinutesSetting extends _$SleepTimerCustomMinutesSetting {
  @override
  int build() => ref.watch(settingsRepositoryProvider).sleepTimerCustomMinutes;

  Future<void> set(int minutes) async {
    await ref
        .read(settingsRepositoryProvider)
        .setSleepTimerCustomMinutes(minutes);
    state = minutes;
  }
}

/// Sleep timer "Fade out".
@Riverpod(keepAlive: true)
class SleepTimerFadeOutSetting extends _$SleepTimerFadeOutSetting {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).sleepTimerFadeOut;

  Future<void> set(bool enabled) async {
    await ref.read(settingsRepositoryProvider).setSleepTimerFadeOut(enabled);
    state = enabled;
  }
}

/// Folders the library shows (empty: every folder). The state holds the
/// stored, normalised paths; listeners hear a change only when the set of
/// paths changes.
@Riverpod(keepAlive: true)
class IncludedFoldersSetting extends _$IncludedFoldersSetting {
  @override
  Set<String> build() => ref.watch(settingsRepositoryProvider).includedFolders;

  Future<void> set(Set<String> paths) async {
    final repository = ref.read(settingsRepositoryProvider);
    await repository.setIncludedFolders(paths);
    state = repository.includedFolders;
  }

  @override
  bool updateShouldNotify(Set<String> previous, Set<String> next) =>
      !setEquals(previous, next);
}

/// When the last readable library scan finished (UTC); null before the
/// first (S-60 "Scan for new music", WI-039). Written by the library
/// scanner's provider when a scan finishes.
@Riverpod(keepAlive: true)
class LastScanAtSetting extends _$LastScanAtSetting {
  @override
  DateTime? build() => ref.watch(settingsRepositoryProvider).lastScanAt;

  Future<void> set(DateTime at) async {
    final repository = ref.read(settingsRepositoryProvider);
    await repository.setLastScanAt(at);
    state = repository.lastScanAt;
  }
}

/// Folders left out of the library. As [IncludedFoldersSetting].
@Riverpod(keepAlive: true)
class ExcludedFoldersSetting extends _$ExcludedFoldersSetting {
  @override
  Set<String> build() => ref.watch(settingsRepositoryProvider).excludedFolders;

  Future<void> set(Set<String> paths) async {
    final repository = ref.read(settingsRepositoryProvider);
    await repository.setExcludedFolders(paths);
    state = repository.excludedFolders;
  }

  @override
  bool updateShouldNotify(Set<String> previous, Set<String> next) =>
      !setEquals(previous, next);
}
