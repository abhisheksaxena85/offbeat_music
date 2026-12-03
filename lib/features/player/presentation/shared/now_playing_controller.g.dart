// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'now_playing_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The current track, or null when nothing is queued.

@ProviderFor(nowPlayingTrack)
final nowPlayingTrackProvider = NowPlayingTrackProvider._();

/// The current track, or null when nothing is queued.

final class NowPlayingTrackProvider
    extends
        $FunctionalProvider<
          NowPlayingTrack?,
          NowPlayingTrack?,
          NowPlayingTrack?
        >
    with $Provider<NowPlayingTrack?> {
  /// The current track, or null when nothing is queued.
  NowPlayingTrackProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingTrackProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingTrackHash();

  @$internal
  @override
  $ProviderElement<NowPlayingTrack?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NowPlayingTrack? create(Ref ref) {
    return nowPlayingTrack(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NowPlayingTrack? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NowPlayingTrack?>(value),
    );
  }
}

String _$nowPlayingTrackHash() => r'11d4eed49cae89bc4c93e1075c92817af49ec517';

/// The track that plays next (the first of Up Next, in play order; with
/// repeat all it wraps), or null: the sleeve peeking beside the current one
/// and Simple's "Up next" line.

@ProviderFor(nowPlayingNext)
final nowPlayingNextProvider = NowPlayingNextProvider._();

/// The track that plays next (the first of Up Next, in play order; with
/// repeat all it wraps), or null: the sleeve peeking beside the current one
/// and Simple's "Up next" line.

final class NowPlayingNextProvider
    extends
        $FunctionalProvider<
          NowPlayingTrack?,
          NowPlayingTrack?,
          NowPlayingTrack?
        >
    with $Provider<NowPlayingTrack?> {
  /// The track that plays next (the first of Up Next, in play order; with
  /// repeat all it wraps), or null: the sleeve peeking beside the current one
  /// and Simple's "Up next" line.
  NowPlayingNextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingNextProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingNextHash();

  @$internal
  @override
  $ProviderElement<NowPlayingTrack?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NowPlayingTrack? create(Ref ref) {
    return nowPlayingNext(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NowPlayingTrack? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NowPlayingTrack?>(value),
    );
  }
}

String _$nowPlayingNextHash() => r'ecfa82fac99269f26e86f11f44bb650b30b5771a';

/// The current track as the library has it (its album and artist ids for
/// the links, its format for Studio's quality chip); null when nothing
/// plays, the item is not a library track, or a rescan removed it. Read
/// again whenever the item changes, also when a tag edit refreshes the
/// playing item (WI-046: its album may have moved, ADR-010).

@ProviderFor(nowPlayingLibraryTrack)
final nowPlayingLibraryTrackProvider = NowPlayingLibraryTrackProvider._();

/// The current track as the library has it (its album and artist ids for
/// the links, its format for Studio's quality chip); null when nothing
/// plays, the item is not a library track, or a rescan removed it. Read
/// again whenever the item changes, also when a tag edit refreshes the
/// playing item (WI-046: its album may have moved, ADR-010).

final class NowPlayingLibraryTrackProvider
    extends $FunctionalProvider<AsyncValue<Track?>, Track?, FutureOr<Track?>>
    with $FutureModifier<Track?>, $FutureProvider<Track?> {
  /// The current track as the library has it (its album and artist ids for
  /// the links, its format for Studio's quality chip); null when nothing
  /// plays, the item is not a library track, or a rescan removed it. Read
  /// again whenever the item changes, also when a tag edit refreshes the
  /// playing item (WI-046: its album may have moved, ADR-010).
  NowPlayingLibraryTrackProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingLibraryTrackProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingLibraryTrackHash();

  @$internal
  @override
  $FutureProviderElement<Track?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Track?> create(Ref ref) {
    return nowPlayingLibraryTrack(ref);
  }
}

String _$nowPlayingLibraryTrackHash() =>
    r'3a855f8d322cf200223c5e8c0fbcaab95a98e55d';

/// "Playing from" for the current track ([NowPlayingSource]); null when
/// nothing is queued. A playlist, mix or artist still being read shows the
/// album until it is known.

@ProviderFor(nowPlayingSource)
final nowPlayingSourceProvider = NowPlayingSourceProvider._();

/// "Playing from" for the current track ([NowPlayingSource]); null when
/// nothing is queued. A playlist, mix or artist still being read shows the
/// album until it is known.

final class NowPlayingSourceProvider
    extends
        $FunctionalProvider<
          NowPlayingSource?,
          NowPlayingSource?,
          NowPlayingSource?
        >
    with $Provider<NowPlayingSource?> {
  /// "Playing from" for the current track ([NowPlayingSource]); null when
  /// nothing is queued. A playlist, mix or artist still being read shows the
  /// album until it is known.
  NowPlayingSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingSourceHash();

  @$internal
  @override
  $ProviderElement<NowPlayingSource?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NowPlayingSource? create(Ref ref) {
    return nowPlayingSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NowPlayingSource? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NowPlayingSource?>(value),
    );
  }
}

String _$nowPlayingSourceHash() => r'e5df2ef4ff75d2f383665cfa6ea0c3809942f4b2';

/// Whether the current track is liked (false while the likes load, and for
/// items that are not library tracks).

@ProviderFor(nowPlayingLiked)
final nowPlayingLikedProvider = NowPlayingLikedProvider._();

/// Whether the current track is liked (false while the likes load, and for
/// items that are not library tracks).

final class NowPlayingLikedProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the current track is liked (false while the likes load, and for
  /// items that are not library tracks).
  NowPlayingLikedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingLikedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingLikedHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return nowPlayingLiked(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$nowPlayingLikedHash() => r'a40a15bc9d365bae2c6b73095ae53a0a679a7dd5';

/// Whether the transport shows "playing" (pause button, round): playing
/// also while loading or buffering, as the docks do.

@ProviderFor(nowPlayingPlaying)
final nowPlayingPlayingProvider = NowPlayingPlayingProvider._();

/// Whether the transport shows "playing" (pause button, round): playing
/// also while loading or buffering, as the docks do.

final class NowPlayingPlayingProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the transport shows "playing" (pause button, round): playing
  /// also while loading or buffering, as the docks do.
  NowPlayingPlayingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingPlayingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingPlayingHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return nowPlayingPlaying(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$nowPlayingPlayingHash() => r'a25b61af3189052a0913824c7e07810dae4da612';

/// Shuffle on or off, and the repeat mode, for the transport's toggles.

@ProviderFor(nowPlayingModes)
final nowPlayingModesProvider = NowPlayingModesProvider._();

/// Shuffle on or off, and the repeat mode, for the transport's toggles.

final class NowPlayingModesProvider
    extends
        $FunctionalProvider<
          ({RepeatMode repeat, bool shuffle}),
          ({RepeatMode repeat, bool shuffle}),
          ({RepeatMode repeat, bool shuffle})
        >
    with $Provider<({RepeatMode repeat, bool shuffle})> {
  /// Shuffle on or off, and the repeat mode, for the transport's toggles.
  NowPlayingModesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingModesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingModesHash();

  @$internal
  @override
  $ProviderElement<({RepeatMode repeat, bool shuffle})> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ({RepeatMode repeat, bool shuffle}) create(Ref ref) {
    return nowPlayingModes(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({RepeatMode repeat, bool shuffle}) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({RepeatMode repeat, bool shuffle})>(
        value,
      ),
    );
  }
}

String _$nowPlayingModesHash() => r'5807ed6b6e630460ae2b227301d037291e43312f';

/// How far the current track has played (for the seek bar and its times),
/// moving every `PlaybackProgress.uiTick` while playing.

@ProviderFor(nowPlayingProgress)
final nowPlayingProgressProvider = NowPlayingProgressProvider._();

/// How far the current track has played (for the seek bar and its times),
/// moving every `PlaybackProgress.uiTick` while playing.

final class NowPlayingProgressProvider
    extends
        $FunctionalProvider<
          PlaybackProgress,
          PlaybackProgress,
          PlaybackProgress
        >
    with $Provider<PlaybackProgress> {
  /// How far the current track has played (for the seek bar and its times),
  /// moving every `PlaybackProgress.uiTick` while playing.
  NowPlayingProgressProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingProgressProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingProgressHash();

  @$internal
  @override
  $ProviderElement<PlaybackProgress> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaybackProgress create(Ref ref) {
    return nowPlayingProgress(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackProgress value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackProgress>(value),
    );
  }
}

String _$nowPlayingProgressHash() =>
    r'b2a28e33c6ea6c7d2875ccbd4f79718cc1dcbe86';

/// The accent of the current track's artwork (Brass while nothing plays,
/// while the first palette is computed, or for grey artwork); the page
/// cross-fades to it on a track change (`AnimatedAccent`, WI-016).

@ProviderFor(nowPlayingAccent)
final nowPlayingAccentProvider = NowPlayingAccentProvider._();

/// The accent of the current track's artwork (Brass while nothing plays,
/// while the first palette is computed, or for grey artwork); the page
/// cross-fades to it on a track change (`AnimatedAccent`, WI-016).

final class NowPlayingAccentProvider
    extends $FunctionalProvider<AccentPalette, AccentPalette, AccentPalette>
    with $Provider<AccentPalette> {
  /// The accent of the current track's artwork (Brass while nothing plays,
  /// while the first palette is computed, or for grey artwork); the page
  /// cross-fades to it on a track change (`AnimatedAccent`, WI-016).
  NowPlayingAccentProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingAccentProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingAccentHash();

  @$internal
  @override
  $ProviderElement<AccentPalette> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccentPalette create(Ref ref) {
    return nowPlayingAccent(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccentPalette value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccentPalette>(value),
    );
  }
}

String _$nowPlayingAccentHash() => r'635de89a6e13685e2087a83d8d558522865d9c24';

/// The current track's quality (Studio's chip); null while unknown.

@ProviderFor(nowPlayingQuality)
final nowPlayingQualityProvider = NowPlayingQualityProvider._();

/// The current track's quality (Studio's chip); null while unknown.

final class NowPlayingQualityProvider
    extends
        $FunctionalProvider<
          NowPlayingQuality?,
          NowPlayingQuality?,
          NowPlayingQuality?
        >
    with $Provider<NowPlayingQuality?> {
  /// The current track's quality (Studio's chip); null while unknown.
  NowPlayingQualityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingQualityProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingQualityHash();

  @$internal
  @override
  $ProviderElement<NowPlayingQuality?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NowPlayingQuality? create(Ref ref) {
    return nowPlayingQuality(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NowPlayingQuality? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NowPlayingQuality?>(value),
    );
  }
}

String _$nowPlayingQualityHash() => r'a795530ce01be9e3eba78faaa8652ff87df6df5a';

/// Where the music plays (Studio's output chip); the phone's speaker until
/// the outputs are read.

@ProviderFor(nowPlayingOutput)
final nowPlayingOutputProvider = NowPlayingOutputProvider._();

/// Where the music plays (Studio's output chip); the phone's speaker until
/// the outputs are read.

final class NowPlayingOutputProvider
    extends $FunctionalProvider<AudioOutput, AudioOutput, AudioOutput>
    with $Provider<AudioOutput> {
  /// Where the music plays (Studio's output chip); the phone's speaker until
  /// the outputs are read.
  NowPlayingOutputProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingOutputProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingOutputHash();

  @$internal
  @override
  $ProviderElement<AudioOutput> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AudioOutput create(Ref ref) {
    return nowPlayingOutput(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AudioOutput value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AudioOutput>(value),
    );
  }
}

String _$nowPlayingOutputHash() => r'8c8c36de5ef840cd4d6abfa8f673b70136d5d953';

/// The Cast device music goes to, or null when it plays on the phone
/// (WI-063): Studio's output chip, the Studio tab and Car mode name it.

@ProviderFor(nowPlayingCastTarget)
final nowPlayingCastTargetProvider = NowPlayingCastTargetProvider._();

/// The Cast device music goes to, or null when it plays on the phone
/// (WI-063): Studio's output chip, the Studio tab and Car mode name it.

final class NowPlayingCastTargetProvider
    extends $FunctionalProvider<CastDevice?, CastDevice?, CastDevice?>
    with $Provider<CastDevice?> {
  /// The Cast device music goes to, or null when it plays on the phone
  /// (WI-063): Studio's output chip, the Studio tab and Car mode name it.
  NowPlayingCastTargetProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingCastTargetProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingCastTargetHash();

  @$internal
  @override
  $ProviderElement<CastDevice?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CastDevice? create(Ref ref) {
    return nowPlayingCastTarget(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CastDevice? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CastDevice?>(value),
    );
  }
}

String _$nowPlayingCastTargetHash() =>
    r'7cef2e6fac61306a6e879ae07eac99000652458e';

/// The current track's lyrics as lines (none while they load, for an item
/// that is not a library track, and when the file has none).

@ProviderFor(nowPlayingLyrics)
final nowPlayingLyricsProvider = NowPlayingLyricsProvider._();

/// The current track's lyrics as lines (none while they load, for an item
/// that is not a library track, and when the file has none).

final class NowPlayingLyricsProvider
    extends
        $FunctionalProvider<
          AsyncValue<LyricLines>,
          LyricLines,
          FutureOr<LyricLines>
        >
    with $FutureModifier<LyricLines>, $FutureProvider<LyricLines> {
  /// The current track's lyrics as lines (none while they load, for an item
  /// that is not a library track, and when the file has none).
  NowPlayingLyricsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingLyricsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingLyricsHash();

  @$internal
  @override
  $FutureProviderElement<LyricLines> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<LyricLines> create(Ref ref) {
    return nowPlayingLyrics(ref);
  }
}

String _$nowPlayingLyricsHash() => r'a918f5b54bee1828f6ec4ba4b6418dee6f8f758e';

/// Studio's lyric line: the line sung now (synced lyrics follow the
/// position), the first line of plain lyrics, or null when the song has
/// none; [loading] until they are read.

@ProviderFor(nowPlayingLyricPreview)
final nowPlayingLyricPreviewProvider = NowPlayingLyricPreviewProvider._();

/// Studio's lyric line: the line sung now (synced lyrics follow the
/// position), the first line of plain lyrics, or null when the song has
/// none; [loading] until they are read.

final class NowPlayingLyricPreviewProvider
    extends
        $FunctionalProvider<
          ({String? line, bool loading}),
          ({String? line, bool loading}),
          ({String? line, bool loading})
        >
    with $Provider<({String? line, bool loading})> {
  /// Studio's lyric line: the line sung now (synced lyrics follow the
  /// position), the first line of plain lyrics, or null when the song has
  /// none; [loading] until they are read.
  NowPlayingLyricPreviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingLyricPreviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingLyricPreviewHash();

  @$internal
  @override
  $ProviderElement<({String? line, bool loading})> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ({String? line, bool loading}) create(Ref ref) {
    return nowPlayingLyricPreview(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({String? line, bool loading}) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({String? line, bool loading})>(
        value,
      ),
    );
  }
}

String _$nowPlayingLyricPreviewHash() =>
    r'57325d2caad76d482bfd410284d472972106e0d8';

/// The current track's waveform levels (0–1, start to end) for Studio's
/// waveform seek; null until made (the plain bar shows meanwhile) or when
/// it cannot be.

@ProviderFor(nowPlayingWaveform)
final nowPlayingWaveformProvider = NowPlayingWaveformProvider._();

/// The current track's waveform levels (0–1, start to end) for Studio's
/// waveform seek; null until made (the plain bar shows meanwhile) or when
/// it cannot be.

final class NowPlayingWaveformProvider
    extends $FunctionalProvider<List<double>?, List<double>?, List<double>?>
    with $Provider<List<double>?> {
  /// The current track's waveform levels (0–1, start to end) for Studio's
  /// waveform seek; null until made (the plain bar shows meanwhile) or when
  /// it cannot be.
  NowPlayingWaveformProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingWaveformProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingWaveformHash();

  @$internal
  @override
  $ProviderElement<List<double>?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<double>? create(Ref ref) {
    return nowPlayingWaveform(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<double>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<double>?>(value),
    );
  }
}

String _$nowPlayingWaveformHash() =>
    r'30dc97046ea46323a1a4aa3b2285de6f82d76d23';

@ProviderFor(nowPlayingActions)
final nowPlayingActionsProvider = NowPlayingActionsProvider._();

final class NowPlayingActionsProvider
    extends
        $FunctionalProvider<
          NowPlayingActions,
          NowPlayingActions,
          NowPlayingActions
        >
    with $Provider<NowPlayingActions> {
  NowPlayingActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingActionsHash();

  @$internal
  @override
  $ProviderElement<NowPlayingActions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NowPlayingActions create(Ref ref) {
    return nowPlayingActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NowPlayingActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NowPlayingActions>(value),
    );
  }
}

String _$nowPlayingActionsHash() => r'45559e9978a0fba6f5df6ed6d0ac71bf6d5cae60';
