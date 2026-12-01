// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(homeClock)
final homeClockProvider = HomeClockProvider._();

final class HomeClockProvider
    extends $FunctionalProvider<HomeClock, HomeClock, HomeClock>
    with $Provider<HomeClock> {
  HomeClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeClockHash();

  @$internal
  @override
  $ProviderElement<HomeClock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HomeClock create(Ref ref) {
    return homeClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeClock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeClock>(value),
    );
  }
}

String _$homeClockHash() => r'7f1a920beb39f2c03bd576b2b2adf2a7ab848d9e';

/// The greeting for now ([HomeGreeting.at]); changes by itself at the next
/// boundary while Home is shown.

@ProviderFor(homeGreeting)
final homeGreetingProvider = HomeGreetingProvider._();

/// The greeting for now ([HomeGreeting.at]); changes by itself at the next
/// boundary while Home is shown.

final class HomeGreetingProvider
    extends $FunctionalProvider<HomeGreeting, HomeGreeting, HomeGreeting>
    with $Provider<HomeGreeting> {
  /// The greeting for now ([HomeGreeting.at]); changes by itself at the next
  /// boundary while Home is shown.
  HomeGreetingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeGreetingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeGreetingHash();

  @$internal
  @override
  $ProviderElement<HomeGreeting> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HomeGreeting create(Ref ref) {
    return homeGreeting(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeGreeting value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeGreeting>(value),
    );
  }
}

String _$homeGreetingHash() => r'fb52e69298e0cabcb534b2f6d44fc3b99306483d';

/// Home's lists ([HomeContent]) and what Home does with them.

@ProviderFor(HomeController)
final homeControllerProvider = HomeControllerProvider._();

/// Home's lists ([HomeContent]) and what Home does with them.
final class HomeControllerProvider
    extends $AsyncNotifierProvider<HomeController, HomeContent> {
  /// Home's lists ([HomeContent]) and what Home does with them.
  HomeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeControllerHash();

  @$internal
  @override
  HomeController create() => HomeController();
}

String _$homeControllerHash() => r'df5a3fe3ff87b358cd1406dec778441bc0b358cf';

/// Home's lists ([HomeContent]) and what Home does with them.

abstract class _$HomeController extends $AsyncNotifier<HomeContent> {
  FutureOr<HomeContent> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<HomeContent>, HomeContent>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<HomeContent>, HomeContent>,
              AsyncValue<HomeContent>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
