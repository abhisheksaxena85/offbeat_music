// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The settings store.
///
/// Loading `shared_preferences` is asynchronous, so the app loads the store
/// once before the first frame (`SharedPreferencesSettingsRepository.load()`)
/// and overrides this provider with it; the settings below can then be read
/// synchronously (first-run redirects, theme). Tests override it the same way.

@ProviderFor(settingsRepository)
final settingsRepositoryProvider = SettingsRepositoryProvider._();

/// The settings store.
///
/// Loading `shared_preferences` is asynchronous, so the app loads the store
/// once before the first frame (`SharedPreferencesSettingsRepository.load()`)
/// and overrides this provider with it; the settings below can then be read
/// synchronously (first-run redirects, theme). Tests override it the same way.

final class SettingsRepositoryProvider
    extends
        $FunctionalProvider<
          SettingsRepository,
          SettingsRepository,
          SettingsRepository
        >
    with $Provider<SettingsRepository> {
  /// The settings store.
  ///
  /// Loading `shared_preferences` is asynchronous, so the app loads the store
  /// once before the first frame (`SharedPreferencesSettingsRepository.load()`)
  /// and overrides this provider with it; the settings below can then be read
  /// synchronously (first-run redirects, theme). Tests override it the same way.
  SettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<SettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SettingsRepository create(Ref ref) {
    return settingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsRepository>(value),
    );
  }
}

String _$settingsRepositoryHash() =>
    r'21eddf31c072646db462977909c2aa1afd00a122';

/// Each setting below holds the stored value. `set` stores the new value
/// first and then updates the state, so listeners hear each change once and
/// only after it is stored; setting the current value again notifies no one.
/// The chosen mode; `null` until "Simple or Studio?" is answered.

@ProviderFor(AppModeSetting)
final appModeSettingProvider = AppModeSettingProvider._();

/// Each setting below holds the stored value. `set` stores the new value
/// first and then updates the state, so listeners hear each change once and
/// only after it is stored; setting the current value again notifies no one.
/// The chosen mode; `null` until "Simple or Studio?" is answered.
final class AppModeSettingProvider
    extends $NotifierProvider<AppModeSetting, AppMode?> {
  /// Each setting below holds the stored value. `set` stores the new value
  /// first and then updates the state, so listeners hear each change once and
  /// only after it is stored; setting the current value again notifies no one.
  /// The chosen mode; `null` until "Simple or Studio?" is answered.
  AppModeSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appModeSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appModeSettingHash();

  @$internal
  @override
  AppModeSetting create() => AppModeSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppMode? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppMode?>(value),
    );
  }
}

String _$appModeSettingHash() => r'ab2cbf5e5073bb2341c241725dfc77f6742651f5';

/// Each setting below holds the stored value. `set` stores the new value
/// first and then updates the state, so listeners hear each change once and
/// only after it is stored; setting the current value again notifies no one.
/// The chosen mode; `null` until "Simple or Studio?" is answered.

abstract class _$AppModeSetting extends $Notifier<AppMode?> {
  AppMode? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppMode?, AppMode?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppMode?, AppMode?>,
              AppMode?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether first run is finished.

@ProviderFor(FirstRunCompleteSetting)
final firstRunCompleteSettingProvider = FirstRunCompleteSettingProvider._();

/// Whether first run is finished.
final class FirstRunCompleteSettingProvider
    extends $NotifierProvider<FirstRunCompleteSetting, bool> {
  /// Whether first run is finished.
  FirstRunCompleteSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'firstRunCompleteSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$firstRunCompleteSettingHash();

  @$internal
  @override
  FirstRunCompleteSetting create() => FirstRunCompleteSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$firstRunCompleteSettingHash() =>
    r'ec88776f4754839b465f2a4bccc995f6cb2c4324';

/// Whether first run is finished.

abstract class _$FirstRunCompleteSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Theme: system, dark or light.

@ProviderFor(ThemeModeSetting)
final themeModeSettingProvider = ThemeModeSettingProvider._();

/// Theme: system, dark or light.
final class ThemeModeSettingProvider
    extends $NotifierProvider<ThemeModeSetting, ThemeMode> {
  /// Theme: system, dark or light.
  ThemeModeSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeModeSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeModeSettingHash();

  @$internal
  @override
  ThemeModeSetting create() => ThemeModeSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeMode>(value),
    );
  }
}

String _$themeModeSettingHash() => r'd9c5b584ebb94bf777eadb914b938ab54b79bea1';

/// Theme: system, dark or light.

abstract class _$ThemeModeSetting extends $Notifier<ThemeMode> {
  ThemeMode build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThemeMode, ThemeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeMode, ThemeMode>,
              ThemeMode,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Accent colour source: from the artwork or one fixed colour.

@ProviderFor(AccentSourceSetting)
final accentSourceSettingProvider = AccentSourceSettingProvider._();

/// Accent colour source: from the artwork or one fixed colour.
final class AccentSourceSettingProvider
    extends $NotifierProvider<AccentSourceSetting, AccentSource> {
  /// Accent colour source: from the artwork or one fixed colour.
  AccentSourceSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accentSourceSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accentSourceSettingHash();

  @$internal
  @override
  AccentSourceSetting create() => AccentSourceSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccentSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccentSource>(value),
    );
  }
}

String _$accentSourceSettingHash() =>
    r'9d5512c3e04d6e6af81c8947359ae9085927c042';

/// Accent colour source: from the artwork or one fixed colour.

abstract class _$AccentSourceSetting extends $Notifier<AccentSource> {
  AccentSource build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AccentSource, AccentSource>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AccentSource, AccentSource>,
              AccentSource,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The swatch used when the accent source is "One fixed colour".

@ProviderFor(FixedAccentSetting)
final fixedAccentSettingProvider = FixedAccentSettingProvider._();

/// The swatch used when the accent source is "One fixed colour".
final class FixedAccentSettingProvider
    extends $NotifierProvider<FixedAccentSetting, FixedAccent> {
  /// The swatch used when the accent source is "One fixed colour".
  FixedAccentSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fixedAccentSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fixedAccentSettingHash();

  @$internal
  @override
  FixedAccentSetting create() => FixedAccentSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FixedAccent value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FixedAccent>(value),
    );
  }
}

String _$fixedAccentSettingHash() =>
    r'2f649ea9ac5b4f75895527c49957224a6b79f028';

/// The swatch used when the accent source is "One fixed colour".

abstract class _$FixedAccentSetting extends $Notifier<FixedAccent> {
  FixedAccent build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FixedAccent, FixedAccent>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FixedAccent, FixedAccent>,
              FixedAccent,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// True black background.

@ProviderFor(TrueBlackSetting)
final trueBlackSettingProvider = TrueBlackSettingProvider._();

/// True black background.
final class TrueBlackSettingProvider
    extends $NotifierProvider<TrueBlackSetting, bool> {
  /// True black background.
  TrueBlackSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trueBlackSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trueBlackSettingHash();

  @$internal
  @override
  TrueBlackSetting create() => TrueBlackSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$trueBlackSettingHash() => r'cff1aa87ef80a8d17b87585402d01ba22aa5747f';

/// True black background.

abstract class _$TrueBlackSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Reduce motion (in-app switch on S-61).

@ProviderFor(ReduceMotionSetting)
final reduceMotionSettingProvider = ReduceMotionSettingProvider._();

/// Reduce motion (in-app switch on S-61).
final class ReduceMotionSettingProvider
    extends $NotifierProvider<ReduceMotionSetting, bool> {
  /// Reduce motion (in-app switch on S-61).
  ReduceMotionSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reduceMotionSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reduceMotionSettingHash();

  @$internal
  @override
  ReduceMotionSetting create() => ReduceMotionSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$reduceMotionSettingHash() =>
    r'd728aee9777d9e266be8667482dec3eeddfdb2db';

/// Reduce motion (in-app switch on S-61).

abstract class _$ReduceMotionSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Sleeve corner style.

@ProviderFor(SleeveCornersSetting)
final sleeveCornersSettingProvider = SleeveCornersSettingProvider._();

/// Sleeve corner style.
final class SleeveCornersSettingProvider
    extends $NotifierProvider<SleeveCornersSetting, SleeveCorners> {
  /// Sleeve corner style.
  SleeveCornersSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleeveCornersSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleeveCornersSettingHash();

  @$internal
  @override
  SleeveCornersSetting create() => SleeveCornersSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SleeveCorners value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SleeveCorners>(value),
    );
  }
}

String _$sleeveCornersSettingHash() =>
    r'19b94ec3616b4d5486ff05b36068be07dd5db587';

/// Sleeve corner style.

abstract class _$SleeveCornersSetting extends $Notifier<SleeveCorners> {
  SleeveCorners build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SleeveCorners, SleeveCorners>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SleeveCorners, SleeveCorners>,
              SleeveCorners,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Crossfade between songs, on or off.

@ProviderFor(CrossfadeEnabledSetting)
final crossfadeEnabledSettingProvider = CrossfadeEnabledSettingProvider._();

/// Crossfade between songs, on or off.
final class CrossfadeEnabledSettingProvider
    extends $NotifierProvider<CrossfadeEnabledSetting, bool> {
  /// Crossfade between songs, on or off.
  CrossfadeEnabledSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'crossfadeEnabledSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$crossfadeEnabledSettingHash();

  @$internal
  @override
  CrossfadeEnabledSetting create() => CrossfadeEnabledSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$crossfadeEnabledSettingHash() =>
    r'1087053fdbee678bd681544d5ac4cbc5cc4cd54f';

/// Crossfade between songs, on or off.

abstract class _$CrossfadeEnabledSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Crossfade length in seconds (1–12).

@ProviderFor(CrossfadeSecondsSetting)
final crossfadeSecondsSettingProvider = CrossfadeSecondsSettingProvider._();

/// Crossfade length in seconds (1–12).
final class CrossfadeSecondsSettingProvider
    extends $NotifierProvider<CrossfadeSecondsSetting, int> {
  /// Crossfade length in seconds (1–12).
  CrossfadeSecondsSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'crossfadeSecondsSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$crossfadeSecondsSettingHash();

  @$internal
  @override
  CrossfadeSecondsSetting create() => CrossfadeSecondsSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$crossfadeSecondsSettingHash() =>
    r'd3318ad63c7bad02470c8086f5dd7344451cbf8a';

/// Crossfade length in seconds (1–12).

abstract class _$CrossfadeSecondsSetting extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Gapless playback.

@ProviderFor(GaplessSetting)
final gaplessSettingProvider = GaplessSettingProvider._();

/// Gapless playback.
final class GaplessSettingProvider
    extends $NotifierProvider<GaplessSetting, bool> {
  /// Gapless playback.
  GaplessSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'gaplessSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$gaplessSettingHash();

  @$internal
  @override
  GaplessSetting create() => GaplessSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$gaplessSettingHash() => r'204610e0d71439910c25db03c0edeb027a411390';

/// Gapless playback.

abstract class _$GaplessSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Normalise volume.

@ProviderFor(NormaliseVolumeSetting)
final normaliseVolumeSettingProvider = NormaliseVolumeSettingProvider._();

/// Normalise volume.
final class NormaliseVolumeSettingProvider
    extends $NotifierProvider<NormaliseVolumeSetting, bool> {
  /// Normalise volume.
  NormaliseVolumeSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'normaliseVolumeSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$normaliseVolumeSettingHash();

  @$internal
  @override
  NormaliseVolumeSetting create() => NormaliseVolumeSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$normaliseVolumeSettingHash() =>
    r'61dc67df209f5003cea39179cdcfc7014ddaa182';

/// Normalise volume.

abstract class _$NormaliseVolumeSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Playback speed (1.0 = Normal).

@ProviderFor(PlaybackSpeedSetting)
final playbackSpeedSettingProvider = PlaybackSpeedSettingProvider._();

/// Playback speed (1.0 = Normal).
final class PlaybackSpeedSettingProvider
    extends $NotifierProvider<PlaybackSpeedSetting, double> {
  /// Playback speed (1.0 = Normal).
  PlaybackSpeedSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackSpeedSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackSpeedSettingHash();

  @$internal
  @override
  PlaybackSpeedSetting create() => PlaybackSpeedSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$playbackSpeedSettingHash() =>
    r'b323e05428dccc1f5a8d3443e1fbb4211a2e2408';

/// Playback speed (1.0 = Normal).

abstract class _$PlaybackSpeedSetting extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Resume after a call.

@ProviderFor(ResumeAfterCallSetting)
final resumeAfterCallSettingProvider = ResumeAfterCallSettingProvider._();

/// Resume after a call.
final class ResumeAfterCallSettingProvider
    extends $NotifierProvider<ResumeAfterCallSetting, bool> {
  /// Resume after a call.
  ResumeAfterCallSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'resumeAfterCallSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$resumeAfterCallSettingHash();

  @$internal
  @override
  ResumeAfterCallSetting create() => ResumeAfterCallSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$resumeAfterCallSettingHash() =>
    r'5f6a63a2a4a770f13cdc02d0c8d96926c09e9400';

/// Resume after a call.

abstract class _$ResumeAfterCallSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Pause when headphones disconnect.

@ProviderFor(PauseOnHeadphonesDisconnectSetting)
final pauseOnHeadphonesDisconnectSettingProvider =
    PauseOnHeadphonesDisconnectSettingProvider._();

/// Pause when headphones disconnect.
final class PauseOnHeadphonesDisconnectSettingProvider
    extends $NotifierProvider<PauseOnHeadphonesDisconnectSetting, bool> {
  /// Pause when headphones disconnect.
  PauseOnHeadphonesDisconnectSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pauseOnHeadphonesDisconnectSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$pauseOnHeadphonesDisconnectSettingHash();

  @$internal
  @override
  PauseOnHeadphonesDisconnectSetting create() =>
      PauseOnHeadphonesDisconnectSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$pauseOnHeadphonesDisconnectSettingHash() =>
    r'a341b5efd32f6751bd9de0e3b546d8928171da80';

/// Pause when headphones disconnect.

abstract class _$PauseOnHeadphonesDisconnectSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Equalizer state of one output route.

@ProviderFor(EqSetting)
final eqSettingProvider = EqSettingFamily._();

/// Equalizer state of one output route.
final class EqSettingProvider extends $NotifierProvider<EqSetting, EqSettings> {
  /// Equalizer state of one output route.
  EqSettingProvider._({
    required EqSettingFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'eqSettingProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$eqSettingHash();

  @override
  String toString() {
    return r'eqSettingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  EqSetting create() => EqSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EqSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EqSettings>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EqSettingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$eqSettingHash() => r'e41884ae532ffa830bc66622cc70885e64404082';

/// Equalizer state of one output route.

final class EqSettingFamily extends $Family
    with
        $ClassFamilyOverride<
          EqSetting,
          EqSettings,
          EqSettings,
          EqSettings,
          String
        > {
  EqSettingFamily._()
    : super(
        retry: null,
        name: r'eqSettingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Equalizer state of one output route.

  EqSettingProvider call(String routeId) =>
      EqSettingProvider._(argument: routeId, from: this);

  @override
  String toString() => r'eqSettingProvider';
}

/// Equalizer state of one output route.

abstract class _$EqSetting extends $Notifier<EqSettings> {
  late final _$args = ref.$arg as String;
  String get routeId => _$args;

  EqSettings build(String routeId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<EqSettings, EqSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EqSettings, EqSettings>,
              EqSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// "Bass boost" and "Wider stereo" of one output route (WI-058).

@ProviderFor(EffectSetting)
final effectSettingProvider = EffectSettingFamily._();

/// "Bass boost" and "Wider stereo" of one output route (WI-058).
final class EffectSettingProvider
    extends $NotifierProvider<EffectSetting, EffectSettings> {
  /// "Bass boost" and "Wider stereo" of one output route (WI-058).
  EffectSettingProvider._({
    required EffectSettingFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'effectSettingProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$effectSettingHash();

  @override
  String toString() {
    return r'effectSettingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  EffectSetting create() => EffectSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EffectSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EffectSettings>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EffectSettingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$effectSettingHash() => r'e2ebb4fb635209b0802ce8a5fd4eddd33673861e';

/// "Bass boost" and "Wider stereo" of one output route (WI-058).

final class EffectSettingFamily extends $Family
    with
        $ClassFamilyOverride<
          EffectSetting,
          EffectSettings,
          EffectSettings,
          EffectSettings,
          String
        > {
  EffectSettingFamily._()
    : super(
        retry: null,
        name: r'effectSettingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// "Bass boost" and "Wider stereo" of one output route (WI-058).

  EffectSettingProvider call(String routeId) =>
      EffectSettingProvider._(argument: routeId, from: this);

  @override
  String toString() => r'effectSettingProvider';
}

/// "Bass boost" and "Wider stereo" of one output route (WI-058).

abstract class _$EffectSetting extends $Notifier<EffectSettings> {
  late final _$args = ref.$arg as String;
  String get routeId => _$args;

  EffectSettings build(String routeId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<EffectSettings, EffectSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EffectSettings, EffectSettings>,
              EffectSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Sleep timer "Custom" length in minutes.

@ProviderFor(SleepTimerCustomMinutesSetting)
final sleepTimerCustomMinutesSettingProvider =
    SleepTimerCustomMinutesSettingProvider._();

/// Sleep timer "Custom" length in minutes.
final class SleepTimerCustomMinutesSettingProvider
    extends $NotifierProvider<SleepTimerCustomMinutesSetting, int> {
  /// Sleep timer "Custom" length in minutes.
  SleepTimerCustomMinutesSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerCustomMinutesSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerCustomMinutesSettingHash();

  @$internal
  @override
  SleepTimerCustomMinutesSetting create() => SleepTimerCustomMinutesSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$sleepTimerCustomMinutesSettingHash() =>
    r'9ca72e0fbfdebdc28d970ae4b9fe809e14471d3f';

/// Sleep timer "Custom" length in minutes.

abstract class _$SleepTimerCustomMinutesSetting extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Sleep timer "Fade out".

@ProviderFor(SleepTimerFadeOutSetting)
final sleepTimerFadeOutSettingProvider = SleepTimerFadeOutSettingProvider._();

/// Sleep timer "Fade out".
final class SleepTimerFadeOutSettingProvider
    extends $NotifierProvider<SleepTimerFadeOutSetting, bool> {
  /// Sleep timer "Fade out".
  SleepTimerFadeOutSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerFadeOutSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerFadeOutSettingHash();

  @$internal
  @override
  SleepTimerFadeOutSetting create() => SleepTimerFadeOutSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$sleepTimerFadeOutSettingHash() =>
    r'5d5641233e92753ba06b11e4b51b53e57902606d';

/// Sleep timer "Fade out".

abstract class _$SleepTimerFadeOutSetting extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Folders the library shows (empty: every folder). The state holds the
/// stored, normalised paths; listeners hear a change only when the set of
/// paths changes.

@ProviderFor(IncludedFoldersSetting)
final includedFoldersSettingProvider = IncludedFoldersSettingProvider._();

/// Folders the library shows (empty: every folder). The state holds the
/// stored, normalised paths; listeners hear a change only when the set of
/// paths changes.
final class IncludedFoldersSettingProvider
    extends $NotifierProvider<IncludedFoldersSetting, Set<String>> {
  /// Folders the library shows (empty: every folder). The state holds the
  /// stored, normalised paths; listeners hear a change only when the set of
  /// paths changes.
  IncludedFoldersSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'includedFoldersSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$includedFoldersSettingHash();

  @$internal
  @override
  IncludedFoldersSetting create() => IncludedFoldersSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$includedFoldersSettingHash() =>
    r'ea6540ffc88ad183628fbc00b68ac755754232c7';

/// Folders the library shows (empty: every folder). The state holds the
/// stored, normalised paths; listeners hear a change only when the set of
/// paths changes.

abstract class _$IncludedFoldersSetting extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// When the last readable library scan finished (UTC); null before the
/// first (S-60 "Scan for new music", WI-039). Written by the library
/// scanner's provider when a scan finishes.

@ProviderFor(LastScanAtSetting)
final lastScanAtSettingProvider = LastScanAtSettingProvider._();

/// When the last readable library scan finished (UTC); null before the
/// first (S-60 "Scan for new music", WI-039). Written by the library
/// scanner's provider when a scan finishes.
final class LastScanAtSettingProvider
    extends $NotifierProvider<LastScanAtSetting, DateTime?> {
  /// When the last readable library scan finished (UTC); null before the
  /// first (S-60 "Scan for new music", WI-039). Written by the library
  /// scanner's provider when a scan finishes.
  LastScanAtSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastScanAtSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastScanAtSettingHash();

  @$internal
  @override
  LastScanAtSetting create() => LastScanAtSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime?>(value),
    );
  }
}

String _$lastScanAtSettingHash() => r'aa805ca8afffce3e9f48fd73ae60fcf07390006b';

/// When the last readable library scan finished (UTC); null before the
/// first (S-60 "Scan for new music", WI-039). Written by the library
/// scanner's provider when a scan finishes.

abstract class _$LastScanAtSetting extends $Notifier<DateTime?> {
  DateTime? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateTime?, DateTime?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateTime?, DateTime?>,
              DateTime?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Folders left out of the library. As [IncludedFoldersSetting].

@ProviderFor(ExcludedFoldersSetting)
final excludedFoldersSettingProvider = ExcludedFoldersSettingProvider._();

/// Folders left out of the library. As [IncludedFoldersSetting].
final class ExcludedFoldersSettingProvider
    extends $NotifierProvider<ExcludedFoldersSetting, Set<String>> {
  /// Folders left out of the library. As [IncludedFoldersSetting].
  ExcludedFoldersSettingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'excludedFoldersSettingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$excludedFoldersSettingHash();

  @$internal
  @override
  ExcludedFoldersSetting create() => ExcludedFoldersSetting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$excludedFoldersSettingHash() =>
    r'c2ce10e54c926112f67751ebb0fe8ba548ba1b26';

/// Folders left out of the library. As [IncludedFoldersSetting].

abstract class _$ExcludedFoldersSetting extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
