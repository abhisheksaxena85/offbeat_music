// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_mode.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which theme the app shows: system, dark or light. Dark is the default
/// (`design-direction.md` §2.1).
///
/// Held in memory for now; the settings store (WI-021) and Appearance
/// (WI-039) persist and change it.

@ProviderFor(ThemeModeController)
final themeModeControllerProvider = ThemeModeControllerProvider._();

/// Which theme the app shows: system, dark or light. Dark is the default
/// (`design-direction.md` §2.1).
///
/// Held in memory for now; the settings store (WI-021) and Appearance
/// (WI-039) persist and change it.
final class ThemeModeControllerProvider
    extends $NotifierProvider<ThemeModeController, ThemeMode> {
  /// Which theme the app shows: system, dark or light. Dark is the default
  /// (`design-direction.md` §2.1).
  ///
  /// Held in memory for now; the settings store (WI-021) and Appearance
  /// (WI-039) persist and change it.
  ThemeModeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeModeControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeModeControllerHash();

  @$internal
  @override
  ThemeModeController create() => ThemeModeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeMode>(value),
    );
  }
}

String _$themeModeControllerHash() =>
    r'e19086c2883cf22543bd8a46e039e2b3eb44680d';

/// Which theme the app shows: system, dark or light. Dark is the default
/// (`design-direction.md` §2.1).
///
/// Held in memory for now; the settings store (WI-021) and Appearance
/// (WI-039) persist and change it.

abstract class _$ThemeModeController extends $Notifier<ThemeMode> {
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
