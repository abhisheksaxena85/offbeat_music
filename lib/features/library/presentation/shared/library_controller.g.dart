// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(libraryNow)
final libraryNowProvider = LibraryNowProvider._();

final class LibraryNowProvider
    extends $FunctionalProvider<LibraryNow, LibraryNow, LibraryNow>
    with $Provider<LibraryNow> {
  LibraryNowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryNowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryNowHash();

  @$internal
  @override
  $ProviderElement<LibraryNow> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LibraryNow create(Ref ref) {
    return libraryNow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryNow value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryNow>(value),
    );
  }
}

String _$libraryNowHash() => r'3d389e632d6973ef97e8d9f5b71678e139f3a3be';

/// The Library's choices ([LibraryChoices]) and its pin actions. Kept while
/// the app runs, so the Library shows the same list, order and layout when
/// the person comes back to it (and after a mode switch); not stored across
/// launches.

@ProviderFor(LibraryController)
final libraryControllerProvider = LibraryControllerProvider._();

/// The Library's choices ([LibraryChoices]) and its pin actions. Kept while
/// the app runs, so the Library shows the same list, order and layout when
/// the person comes back to it (and after a mode switch); not stored across
/// launches.
final class LibraryControllerProvider
    extends $NotifierProvider<LibraryController, LibraryChoices> {
  /// The Library's choices ([LibraryChoices]) and its pin actions. Kept while
  /// the app runs, so the Library shows the same list, order and layout when
  /// the person comes back to it (and after a mode switch); not stored across
  /// launches.
  LibraryControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryControllerHash();

  @$internal
  @override
  LibraryController create() => LibraryController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryChoices value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryChoices>(value),
    );
  }
}

String _$libraryControllerHash() => r'1a6d88a4e6596161065ed95fe44da104abebd798';

/// The Library's choices ([LibraryChoices]) and its pin actions. Kept while
/// the app runs, so the Library shows the same list, order and layout when
/// the person comes back to it (and after a mode switch); not stored across
/// launches.

abstract class _$LibraryController extends $Notifier<LibraryChoices> {
  LibraryChoices build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LibraryChoices, LibraryChoices>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LibraryChoices, LibraryChoices>,
              LibraryChoices,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// [mode]'s Library: the chosen list in the order and layout [mode] shows
/// ([LibraryChoices.sortIn], [LibraryChoices.layoutIn]), the pins, and
/// whether the library is empty. Rebuilds when a choice or any list
/// behind it changes.

@ProviderFor(libraryContent)
final libraryContentProvider = LibraryContentFamily._();

/// [mode]'s Library: the chosen list in the order and layout [mode] shows
/// ([LibraryChoices.sortIn], [LibraryChoices.layoutIn]), the pins, and
/// whether the library is empty. Rebuilds when a choice or any list
/// behind it changes.

final class LibraryContentProvider
    extends
        $FunctionalProvider<
          AsyncValue<LibraryContent>,
          LibraryContent,
          FutureOr<LibraryContent>
        >
    with $FutureModifier<LibraryContent>, $FutureProvider<LibraryContent> {
  /// [mode]'s Library: the chosen list in the order and layout [mode] shows
  /// ([LibraryChoices.sortIn], [LibraryChoices.layoutIn]), the pins, and
  /// whether the library is empty. Rebuilds when a choice or any list
  /// behind it changes.
  LibraryContentProvider._({
    required LibraryContentFamily super.from,
    required AppMode super.argument,
  }) : super(
         retry: null,
         name: r'libraryContentProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$libraryContentHash();

  @override
  String toString() {
    return r'libraryContentProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<LibraryContent> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LibraryContent> create(Ref ref) {
    final argument = this.argument as AppMode;
    return libraryContent(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LibraryContentProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$libraryContentHash() => r'e855d588a7f6d321a0f51146c08ee7322d5d23bb';

/// [mode]'s Library: the chosen list in the order and layout [mode] shows
/// ([LibraryChoices.sortIn], [LibraryChoices.layoutIn]), the pins, and
/// whether the library is empty. Rebuilds when a choice or any list
/// behind it changes.

final class LibraryContentFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<LibraryContent>, AppMode> {
  LibraryContentFamily._()
    : super(
        retry: null,
        name: r'libraryContentProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// [mode]'s Library: the chosen list in the order and layout [mode] shows
  /// ([LibraryChoices.sortIn], [LibraryChoices.layoutIn]), the pins, and
  /// whether the library is empty. Rebuilds when a choice or any list
  /// behind it changes.

  LibraryContentProvider call(AppMode mode) =>
      LibraryContentProvider._(argument: mode, from: this);

  @override
  String toString() => r'libraryContentProvider';
}
