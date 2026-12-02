// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tag_editor_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The song [trackId], read once when the editor opens; null when it is not
/// a library song (any more).

@ProviderFor(tagEditorSong)
final tagEditorSongProvider = TagEditorSongFamily._();

/// The song [trackId], read once when the editor opens; null when it is not
/// a library song (any more).

final class TagEditorSongProvider
    extends
        $FunctionalProvider<
          AsyncValue<TagEditorSong?>,
          TagEditorSong?,
          FutureOr<TagEditorSong?>
        >
    with $FutureModifier<TagEditorSong?>, $FutureProvider<TagEditorSong?> {
  /// The song [trackId], read once when the editor opens; null when it is not
  /// a library song (any more).
  TagEditorSongProvider._({
    required TagEditorSongFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'tagEditorSongProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tagEditorSongHash();

  @override
  String toString() {
    return r'tagEditorSongProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<TagEditorSong?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TagEditorSong?> create(Ref ref) {
    final argument = this.argument as String;
    return tagEditorSong(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TagEditorSongProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tagEditorSongHash() => r'e7ae8b3a533b84d0227e93d7a2fdb45bd35b22c3';

/// The song [trackId], read once when the editor opens; null when it is not
/// a library song (any more).

final class TagEditorSongFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<TagEditorSong?>, String> {
  TagEditorSongFamily._()
    : super(
        retry: null,
        name: r'tagEditorSongProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The song [trackId], read once when the editor opens; null when it is not
  /// a library song (any more).

  TagEditorSongProvider call(String trackId) =>
      TagEditorSongProvider._(argument: trackId, from: this);

  @override
  String toString() => r'tagEditorSongProvider';
}
