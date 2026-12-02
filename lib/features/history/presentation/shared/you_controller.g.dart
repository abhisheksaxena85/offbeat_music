// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'you_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// This week's listening, day by day; follows new plays.

@ProviderFor(youWeek)
final youWeekProvider = YouWeekProvider._();

/// This week's listening, day by day; follows new plays.

final class YouWeekProvider
    extends $FunctionalProvider<AsyncValue<YouWeek>, YouWeek, FutureOr<YouWeek>>
    with $FutureModifier<YouWeek>, $FutureProvider<YouWeek> {
  /// This week's listening, day by day; follows new plays.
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

String _$youWeekHash() => r'4cc4c6ca67fc801f4a72d8d2100a5eaa0533b49c';
