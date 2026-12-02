// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'track_info_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The song [trackId] with its tag edits applied, kept up to date (a tag
/// edit shows at once); null when it is not a library song (any more).

@ProviderFor(trackInfoTrack)
final trackInfoTrackProvider = TrackInfoTrackFamily._();

/// The song [trackId] with its tag edits applied, kept up to date (a tag
/// edit shows at once); null when it is not a library song (any more).

final class TrackInfoTrackProvider
    extends $FunctionalProvider<AsyncValue<Track?>, Track?, Stream<Track?>>
    with $FutureModifier<Track?>, $StreamProvider<Track?> {
  /// The song [trackId] with its tag edits applied, kept up to date (a tag
  /// edit shows at once); null when it is not a library song (any more).
  TrackInfoTrackProvider._({
    required TrackInfoTrackFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'trackInfoTrackProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackInfoTrackHash();

  @override
  String toString() {
    return r'trackInfoTrackProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<Track?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Track?> create(Ref ref) {
    final argument = this.argument as String;
    return trackInfoTrack(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TrackInfoTrackProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackInfoTrackHash() => r'8a4b3d594a13c967bd7444e3cd41ed1e27c77e38';

/// The song [trackId] with its tag edits applied, kept up to date (a tag
/// edit shows at once); null when it is not a library song (any more).

final class TrackInfoTrackFamily extends $Family
    with $FunctionalFamilyOverride<Stream<Track?>, String> {
  TrackInfoTrackFamily._()
    : super(
        retry: null,
        name: r'trackInfoTrackProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The song [trackId] with its tag edits applied, kept up to date (a tag
  /// edit shows at once); null when it is not a library song (any more).

  TrackInfoTrackProvider call(String trackId) =>
      TrackInfoTrackProvider._(argument: trackId, from: this);

  @override
  String toString() => r'trackInfoTrackProvider';
}
