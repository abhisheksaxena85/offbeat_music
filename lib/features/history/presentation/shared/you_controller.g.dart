// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'you_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// This week's listening, day by day; follows new plays. The same week,
/// the same totals as Listening stats' "Week" (WI-048).

@ProviderFor(youWeek)
final youWeekProvider = YouWeekProvider._();

/// This week's listening, day by day; follows new plays. The same week,
/// the same totals as Listening stats' "Week" (WI-048).

final class YouWeekProvider
    extends $FunctionalProvider<AsyncValue<YouWeek>, YouWeek, FutureOr<YouWeek>>
    with $FutureModifier<YouWeek>, $FutureProvider<YouWeek> {
  /// This week's listening, day by day; follows new plays. The same week,
  /// the same totals as Listening stats' "Week" (WI-048).
  YouWeekProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'youWeekProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$youWeekHash();

  @$internal
  @override
  $FutureProviderElement<YouWeek> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<YouWeek> create(Ref ref) {
    return youWeek(ref);
  }
}

String _$youWeekHash() => r'a551abcffb96173eeb5791f4e7e3624d7e9bfb41';
