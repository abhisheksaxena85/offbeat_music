// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_sections_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The start of today (local time); changes by itself at midnight while
/// Home is shown, so the mixes and "this week" move on with the day.

@ProviderFor(homeDay)
final homeDayProvider = HomeDayProvider._();

/// The start of today (local time); changes by itself at midnight while
/// Home is shown, so the mixes and "this week" move on with the day.

final class HomeDayProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// The start of today (local time); changes by itself at midnight while
  /// Home is shown, so the mixes and "this week" move on with the day.
  HomeDayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDayHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return homeDay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$homeDayHash() => r'9942708ff0963fa171cd137a9eefdf5a099e5422';

/// Today's mixes ([dailyMixes]): from every track with its plays before
/// today, so they stay the same all day; a scan that changes the library
/// changes them.

@ProviderFor(homeDailyMixes)
final homeDailyMixesProvider = HomeDailyMixesProvider._();

/// Today's mixes ([dailyMixes]): from every track with its plays before
/// today, so they stay the same all day; a scan that changes the library
/// changes them.

final class HomeDailyMixesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DailyMix>>,
          List<DailyMix>,
          FutureOr<List<DailyMix>>
        >
    with $FutureModifier<List<DailyMix>>, $FutureProvider<List<DailyMix>> {
  /// Today's mixes ([dailyMixes]): from every track with its plays before
  /// today, so they stay the same all day; a scan that changes the library
  /// changes them.
  HomeDailyMixesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeDailyMixesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeDailyMixesHash();

  @$internal
  @override
  $FutureProviderElement<List<DailyMix>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<DailyMix>> create(Ref ref) {
    return homeDailyMixes(ref);
  }
}

String _$homeDailyMixesHash() => r'fd0cc671a7e4db44c892eb77391eb8dd8d99fd37';

/// The mood chips to show after "For you": the moods at least one of the
/// library's genres fits ([genreFitsMood]), in chip order. None: Home
/// leaves the chip row out.

@ProviderFor(homeMoods)
final homeMoodsProvider = HomeMoodsProvider._();

/// The mood chips to show after "For you": the moods at least one of the
/// library's genres fits ([genreFitsMood]), in chip order. None: Home
/// leaves the chip row out.

final class HomeMoodsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<HomeMood>>,
          List<HomeMood>,
          FutureOr<List<HomeMood>>
        >
    with $FutureModifier<List<HomeMood>>, $FutureProvider<List<HomeMood>> {
  /// The mood chips to show after "For you": the moods at least one of the
  /// library's genres fits ([genreFitsMood]), in chip order. None: Home
  /// leaves the chip row out.
  HomeMoodsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeMoodsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeMoodsHash();

  @$internal
  @override
  $FutureProviderElement<List<HomeMood>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<HomeMood>> create(Ref ref) {
    return homeMoods(ref);
  }
}

String _$homeMoodsHash() => r'e41cdb2f901b82ec0ab9b10416bfb1418450ff06';

/// The stats teaser: listening since Monday 00:00 of this week.

@ProviderFor(homeWeekListening)
final homeWeekListeningProvider = HomeWeekListeningProvider._();

/// The stats teaser: listening since Monday 00:00 of this week.

final class HomeWeekListeningProvider
    extends
        $FunctionalProvider<
          AsyncValue<ListeningSummary>,
          ListeningSummary,
          FutureOr<ListeningSummary>
        >
    with $FutureModifier<ListeningSummary>, $FutureProvider<ListeningSummary> {
  /// The stats teaser: listening since Monday 00:00 of this week.
  HomeWeekListeningProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeWeekListeningProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeWeekListeningHash();

  @$internal
  @override
  $FutureProviderElement<ListeningSummary> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ListeningSummary> create(Ref ref) {
    return homeWeekListening(ref);
  }
}

String _$homeWeekListeningHash() => r'e28cb47ff71daffc5a13bd708993d09e5308ef0a';
