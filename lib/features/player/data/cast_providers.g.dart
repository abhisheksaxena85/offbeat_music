// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cast_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [CastService]; tests override it with a fake.

@ProviderFor(castService)
final castServiceProvider = CastServiceProvider._();

/// The app's [CastService]; tests override it with a fake.

final class CastServiceProvider
    extends $FunctionalProvider<CastService, CastService, CastService>
    with $Provider<CastService> {
  /// The app's [CastService]; tests override it with a fake.
  CastServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castServiceHash();

  @$internal
  @override
  $ProviderElement<CastService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CastService create(Ref ref) {
    return castService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CastService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CastService>(value),
    );
  }
}

String _$castServiceHash() => r'bd2c5864f5fb0c11c26c63cc9acdfb64c11ae72f';

/// The cast session now and on every change.

@ProviderFor(castSession)
final castSessionProvider = CastSessionProvider._();

/// The cast session now and on every change.

final class CastSessionProvider
    extends
        $FunctionalProvider<
          AsyncValue<CastSessionState>,
          CastSessionState,
          Stream<CastSessionState>
        >
    with $FutureModifier<CastSessionState>, $StreamProvider<CastSessionState> {
  /// The cast session now and on every change.
  CastSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castSessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castSessionHash();

  @$internal
  @override
  $StreamProviderElement<CastSessionState> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<CastSessionState> create(Ref ref) {
    return castSession(ref);
  }
}

String _$castSessionHash() => r'b372e96fe5d17689efae95e5095ade69ad5a1b57';

/// The Cast receivers on the Wi-Fi; the search runs only while this is
/// watched (the device picker is open). Watching it also starts the
/// hand-over ([castHandoverProvider]): a session can only be started with
/// a device found here.

@ProviderFor(castDevices)
final castDevicesProvider = CastDevicesProvider._();

/// The Cast receivers on the Wi-Fi; the search runs only while this is
/// watched (the device picker is open). Watching it also starts the
/// hand-over ([castHandoverProvider]): a session can only be started with
/// a device found here.

final class CastDevicesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CastDevice>>,
          List<CastDevice>,
          Stream<List<CastDevice>>
        >
    with $FutureModifier<List<CastDevice>>, $StreamProvider<List<CastDevice>> {
  /// The Cast receivers on the Wi-Fi; the search runs only while this is
  /// watched (the device picker is open). Watching it also starts the
  /// hand-over ([castHandoverProvider]): a session can only be started with
  /// a device found here.
  CastDevicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castDevicesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castDevicesHash();

  @$internal
  @override
  $StreamProviderElement<List<CastDevice>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<CastDevice>> create(Ref ref) {
    return castDevices(ref);
  }
}

String _$castDevicesHash() => r'd7076c09a6489ed2e8ec538f148a142a408d01d0';

/// The phone's file server for the receiver (WI-062); tests override it.

@ProviderFor(castMediaServer)
final castMediaServerProvider = CastMediaServerProvider._();

/// The phone's file server for the receiver (WI-062); tests override it.

final class CastMediaServerProvider
    extends
        $FunctionalProvider<CastMediaServer, CastMediaServer, CastMediaServer>
    with $Provider<CastMediaServer> {
  /// The phone's file server for the receiver (WI-062); tests override it.
  CastMediaServerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castMediaServerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castMediaServerHash();

  @$internal
  @override
  $ProviderElement<CastMediaServer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CastMediaServer create(Ref ref) {
    return castMediaServer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CastMediaServer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CastMediaServer>(value),
    );
  }
}

String _$castMediaServerHash() => r'460912729663f4d6e5864565ae7f2891f576b679';

/// Makes a player for the session's receiver; tests override it.

@ProviderFor(castRemotePlayer)
final castRemotePlayerProvider = CastRemotePlayerProvider._();

/// Makes a player for the session's receiver; tests override it.

final class CastRemotePlayerProvider
    extends
        $FunctionalProvider<
          RemotePlayer Function(),
          RemotePlayer Function(),
          RemotePlayer Function()
        >
    with $Provider<RemotePlayer Function()> {
  /// Makes a player for the session's receiver; tests override it.
  CastRemotePlayerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castRemotePlayerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castRemotePlayerHash();

  @$internal
  @override
  $ProviderElement<RemotePlayer Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RemotePlayer Function() create(Ref ref) {
    return castRemotePlayer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RemotePlayer Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RemotePlayer Function()>(value),
    );
  }
}

String _$castRemotePlayerHash() => r'51a0ce5130bda18c641d4b2460800fa448ef414e';

/// Hands playback to the receiver and back as the session comes and goes.

@ProviderFor(castHandover)
final castHandoverProvider = CastHandoverProvider._();

/// Hands playback to the receiver and back as the session comes and goes.

final class CastHandoverProvider
    extends $FunctionalProvider<CastHandover, CastHandover, CastHandover>
    with $Provider<CastHandover> {
  /// Hands playback to the receiver and back as the session comes and goes.
  CastHandoverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castHandoverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castHandoverHash();

  @$internal
  @override
  $ProviderElement<CastHandover> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CastHandover create(Ref ref) {
    return castHandover(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CastHandover value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CastHandover>(value),
    );
  }
}

String _$castHandoverHash() => r'72c21876c5dc09fb37d721d38e2bccfa09cbc1f1';
