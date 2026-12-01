// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playlist_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Studio's order for the list [playlistId] while its screen is open;
/// null is the list's default ([PlaylistContent.defaultSort]).

@ProviderFor(PlaylistSortChoice)
final playlistSortChoiceProvider = PlaylistSortChoiceFamily._();

/// Studio's order for the list [playlistId] while its screen is open;
/// null is the list's default ([PlaylistContent.defaultSort]).
final class PlaylistSortChoiceProvider
    extends $NotifierProvider<PlaylistSortChoice, PlaylistSort?> {
  /// Studio's order for the list [playlistId] while its screen is open;
  /// null is the list's default ([PlaylistContent.defaultSort]).
  PlaylistSortChoiceProvider._({
    required PlaylistSortChoiceFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'playlistSortChoiceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$playlistSortChoiceHash();

  @override
  String toString() {
    return r'playlistSortChoiceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PlaylistSortChoice create() => PlaylistSortChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaylistSort? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaylistSort?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PlaylistSortChoiceProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$playlistSortChoiceHash() =>
    r'87bf289b462ca4579e11f3e422c1b5d377361fab';

/// Studio's order for the list [playlistId] while its screen is open;
/// null is the list's default ([PlaylistContent.defaultSort]).

final class PlaylistSortChoiceFamily extends $Family
    with
        $ClassFamilyOverride<
          PlaylistSortChoice,
          PlaylistSort?,
          PlaylistSort?,
          PlaylistSort?,
          String
        > {
  PlaylistSortChoiceFamily._()
    : super(
        retry: null,
        name: r'playlistSortChoiceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Studio's order for the list [playlistId] while its screen is open;
  /// null is the list's default ([PlaylistContent.defaultSort]).

  PlaylistSortChoiceProvider call(String playlistId) =>
      PlaylistSortChoiceProvider._(argument: playlistId, from: this);

  @override
  String toString() => r'playlistSortChoiceProvider';
}

/// Studio's order for the list [playlistId] while its screen is open;
/// null is the list's default ([PlaylistContent.defaultSort]).

abstract class _$PlaylistSortChoice extends $Notifier<PlaylistSort?> {
  late final _$args = ref.$arg as String;
  String get playlistId => _$args;

  PlaylistSort? build(String playlistId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlaylistSort?, PlaylistSort?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlaylistSort?, PlaylistSort?>,
              PlaylistSort?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The list a route's [playlistId] names, and what its screen does:
/// Play, Shuffle and a tapped song start it as the queue with its source
/// (WI-055), in the order shown (the screen passes it: Studio's sort,
/// Simple's default); an app playlist's songs can be dragged to a new place
/// and taken out, a Liked song unliked, each with "Undo".
///
/// Null when it is not there: no such playlist (deleted), a mix that is
/// not among today's, or an id that names nothing.

@ProviderFor(PlaylistController)
final playlistControllerProvider = PlaylistControllerFamily._();

/// The list a route's [playlistId] names, and what its screen does:
/// Play, Shuffle and a tapped song start it as the queue with its source
/// (WI-055), in the order shown (the screen passes it: Studio's sort,
/// Simple's default); an app playlist's songs can be dragged to a new place
/// and taken out, a Liked song unliked, each with "Undo".
///
/// Null when it is not there: no such playlist (deleted), a mix that is
/// not among today's, or an id that names nothing.
final class PlaylistControllerProvider
    extends $AsyncNotifierProvider<PlaylistController, PlaylistContent?> {
  /// The list a route's [playlistId] names, and what its screen does:
  /// Play, Shuffle and a tapped song start it as the queue with its source
  /// (WI-055), in the order shown (the screen passes it: Studio's sort,
  /// Simple's default); an app playlist's songs can be dragged to a new place
  /// and taken out, a Liked song unliked, each with "Undo".
  ///
  /// Null when it is not there: no such playlist (deleted), a mix that is
  /// not among today's, or an id that names nothing.
  PlaylistControllerProvider._({
    required PlaylistControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'playlistControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$playlistControllerHash();

  @override
  String toString() {
    return r'playlistControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PlaylistController create() => PlaylistController();

  @override
  bool operator ==(Object other) {
    return other is PlaylistControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$playlistControllerHash() =>
    r'9f745be0a30cbfea12ea137ff2abc4dda07666e0';

/// The list a route's [playlistId] names, and what its screen does:
/// Play, Shuffle and a tapped song start it as the queue with its source
/// (WI-055), in the order shown (the screen passes it: Studio's sort,
/// Simple's default); an app playlist's songs can be dragged to a new place
/// and taken out, a Liked song unliked, each with "Undo".
///
/// Null when it is not there: no such playlist (deleted), a mix that is
/// not among today's, or an id that names nothing.

final class PlaylistControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          PlaylistController,
          AsyncValue<PlaylistContent?>,
          PlaylistContent?,
          FutureOr<PlaylistContent?>,
          String
        > {
  PlaylistControllerFamily._()
    : super(
        retry: null,
        name: r'playlistControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The list a route's [playlistId] names, and what its screen does:
  /// Play, Shuffle and a tapped song start it as the queue with its source
  /// (WI-055), in the order shown (the screen passes it: Studio's sort,
  /// Simple's default); an app playlist's songs can be dragged to a new place
  /// and taken out, a Liked song unliked, each with "Undo".
  ///
  /// Null when it is not there: no such playlist (deleted), a mix that is
  /// not among today's, or an id that names nothing.

  PlaylistControllerProvider call(String playlistId) =>
      PlaylistControllerProvider._(argument: playlistId, from: this);

  @override
  String toString() => r'playlistControllerProvider';
}

/// The list a route's [playlistId] names, and what its screen does:
/// Play, Shuffle and a tapped song start it as the queue with its source
/// (WI-055), in the order shown (the screen passes it: Studio's sort,
/// Simple's default); an app playlist's songs can be dragged to a new place
/// and taken out, a Liked song unliked, each with "Undo".
///
/// Null when it is not there: no such playlist (deleted), a mix that is
/// not among today's, or an id that names nothing.

abstract class _$PlaylistController extends $AsyncNotifier<PlaylistContent?> {
  late final _$args = ref.$arg as String;
  String get playlistId => _$args;

  FutureOr<PlaylistContent?> build(String playlistId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PlaylistContent?>, PlaylistContent?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PlaylistContent?>, PlaylistContent?>,
              AsyncValue<PlaylistContent?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
