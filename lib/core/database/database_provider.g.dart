// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's database, shared by every feature's `data/` layer (ADR-004).
///
/// The app opens it once (`AppDatabase.openDefault()`, WI-026) and overrides
/// this provider with it; tests override it with
/// `AppDatabase(NativeDatabase.memory())`. Whoever opens the database closes
/// it.

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

/// The app's database, shared by every feature's `data/` layer (ADR-004).
///
/// The app opens it once (`AppDatabase.openDefault()`, WI-026) and overrides
/// this provider with it; tests override it with
/// `AppDatabase(NativeDatabase.memory())`. Whoever opens the database closes
/// it.

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  /// The app's database, shared by every feature's `data/` layer (ADR-004).
  ///
  /// The app opens it once (`AppDatabase.openDefault()`, WI-026) and overrides
  /// this provider with it; tests override it with
  /// `AppDatabase(NativeDatabase.memory())`. Whoever opens the database closes
  /// it.
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'c41139084e0143961040c27863b982da09df3a4a';
