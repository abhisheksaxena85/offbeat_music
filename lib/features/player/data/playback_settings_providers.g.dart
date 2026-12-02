// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playback_settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Plays the stored playback settings (WI-042): speed, "Normalise volume"
/// and "Gapless playback" reach the audio handler now and on every change,
/// from either mode's Settings or the speed tool. Crossfade (WI-043) too:
/// off, or on with the stored length (S-51's slider) in Studio and the
/// default length ([SettingsDefaults.crossfadeSeconds], 6 s) in Simple,
/// whose S-60 switch has no length. Start-up reads it once
/// (`appReady`, beside `equalizerSyncProvider`); it then runs for the life
/// of the app. A change the player refuses is logged; the next one tries
/// again.
///
/// It listens through the container, not `ref.listen`, for the reason
/// `equalizerSyncProvider` gives (nothing listens to `appReady` after S-01).

@ProviderFor(playbackSettingsSync)
final playbackSettingsSyncProvider = PlaybackSettingsSyncProvider._();

/// Plays the stored playback settings (WI-042): speed, "Normalise volume"
/// and "Gapless playback" reach the audio handler now and on every change,
/// from either mode's Settings or the speed tool. Crossfade (WI-043) too:
/// off, or on with the stored length (S-51's slider) in Studio and the
/// default length ([SettingsDefaults.crossfadeSeconds], 6 s) in Simple,
/// whose S-60 switch has no length. Start-up reads it once
/// (`appReady`, beside `equalizerSyncProvider`); it then runs for the life
/// of the app. A change the player refuses is logged; the next one tries
/// again.
///
/// It listens through the container, not `ref.listen`, for the reason
/// `equalizerSyncProvider` gives (nothing listens to `appReady` after S-01).

final class PlaybackSettingsSyncProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Plays the stored playback settings (WI-042): speed, "Normalise volume"
  /// and "Gapless playback" reach the audio handler now and on every change,
  /// from either mode's Settings or the speed tool. Crossfade (WI-043) too:
  /// off, or on with the stored length (S-51's slider) in Studio and the
  /// default length ([SettingsDefaults.crossfadeSeconds], 6 s) in Simple,
  /// whose S-60 switch has no length. Start-up reads it once
  /// (`appReady`, beside `equalizerSyncProvider`); it then runs for the life
  /// of the app. A change the player refuses is logged; the next one tries
  /// again.
  ///
  /// It listens through the container, not `ref.listen`, for the reason
  /// `equalizerSyncProvider` gives (nothing listens to `appReady` after S-01).
  PlaybackSettingsSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackSettingsSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackSettingsSyncHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return playbackSettingsSync(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$playbackSettingsSyncHash() =>
    r'c65ac45cbabf9e9d9dab3f078415695cd5441121';
