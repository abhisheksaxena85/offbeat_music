// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'listening_stats_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The [period] that holds today, from its plays; follows new plays and a
/// cleared history.

@ProviderFor(listeningStats)
final listeningStatsProvider = ListeningStatsFamily._();

/// The [period] that holds today, from its plays; follows new plays and a
/// cleared history.

final class ListeningStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ListeningStats>,
          ListeningStats,
          FutureOr<ListeningStats>
        >
    with $FutureModifier<ListeningStats>, $FutureProvider<ListeningStats> {
  /// The [period] that holds today, from its plays; follows new plays and a
  /// cleared history.
  ListeningStatsProvider._({
    required ListeningStatsFamily super.from,
    required StatsPeriod super.argument,
  }) : super(
         retry: null,
         name: r'listeningStatsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$listeningStatsHash();

  @override
  String toString() {
    return r'listeningStatsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ListeningStats> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ListeningStats> create(Ref ref) {
    final argument = this.argument as StatsPeriod;
    return listeningStats(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ListeningStatsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$listeningStatsHash() => r'95058d194ba1ff7b07849d4a43927d30c8a4f46a';

/// The [period] that holds today, from its plays; follows new plays and a
/// cleared history.

final class ListeningStatsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ListeningStats>, StatsPeriod> {
  ListeningStatsFamily._()
    : super(
        retry: null,
        name: r'listeningStatsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The [period] that holds today, from its plays; follows new plays and a
  /// cleared history.

  ListeningStatsProvider call(StatsPeriod period) =>
      ListeningStatsProvider._(argument: period, from: this);

  @override
  String toString() => r'listeningStatsProvider';
}
