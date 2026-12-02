import 'package:flutter/foundation.dart';

/// What the home-screen widgets (S-71, WI-050) show, in pure Dart: built by
/// `homeWidgetSnapshotProvider` from the player's providers and written to
/// the Android widgets by `HomeWidgetBridge`.

/// A song as a widget shows it: title, artist and its artwork, if any.
@immutable
final class WidgetTrack {
  const WidgetTrack({required this.title, this.artist = '', this.artwork});

  final String title;

  /// Empty when the song has no artist.
  final String artist;

  /// The local artwork file; null when the song has none.
  final Uri? artwork;

  @override
  bool operator ==(Object other) =>
      other is WidgetTrack &&
      other.title == title &&
      other.artist == artist &&
      other.artwork == artwork;

  @override
  int get hashCode => Object.hash(title, artist, artwork);

  @override
  String toString() => 'WidgetTrack($title, $artist, $artwork)';
}

/// Everything the three widgets draw (`A-S71-Widget`, `B-S71-Widget`).
///
/// - [track] null: nothing has played yet ("Nothing playing").
/// - [playing]: the play / pause button shows pause.
/// - [progress]: how far the song has played, 0–1 (the wide widget's bar);
///   null when unknown or not shown (Simple mode has no wide widget).
/// - [accent], [accentLight], [onAccent]: the artwork's accent palette
///   (`design-direction.md` §2.2), as ARGB values: the play button's fill
///   and its icon, and the progress bar.
/// - [studio]: Studio mode (wide and large widgets); Simple has the small
///   one only.
/// - [upNext]: the next songs in play order, at most [maxUpNext] (the
///   large widget's "Up next"); empty in Simple mode.
@immutable
final class WidgetSnapshot {
  WidgetSnapshot({
    this.track,
    this.playing = false,
    this.progress,
    required this.accent,
    required this.accentLight,
    required this.onAccent,
    this.studio = false,
    List<WidgetTrack> upNext = const [],
  }) : upNext = List.unmodifiable(upNext.take(maxUpNext));

  /// The large widget lists three songs.
  static const maxUpNext = 3;

  final WidgetTrack? track;
  final bool playing;
  final double? progress;
  final int accent;
  final int accentLight;
  final int onAccent;
  final bool studio;
  final List<WidgetTrack> upNext;

  @override
  bool operator ==(Object other) =>
      other is WidgetSnapshot &&
      other.track == track &&
      other.playing == playing &&
      other.progress == progress &&
      other.accent == accent &&
      other.accentLight == accentLight &&
      other.onAccent == onAccent &&
      other.studio == studio &&
      listEquals(other.upNext, upNext);

  @override
  int get hashCode => Object.hash(
    track,
    playing,
    progress,
    accent,
    accentLight,
    onAccent,
    studio,
    Object.hashAll(upNext),
  );

  @override
  String toString() =>
      'WidgetSnapshot($track, playing: $playing, progress: $progress, '
      'studio: $studio, upNext: ${upNext.length})';
}

/// The keys the widgets read in the shared store (Android: the
/// `HomeWidgetPreferences` shared preferences of the home_widget package).
/// The Kotlin widgets (`android/app/src/main/kotlin/.../widgets/`) use the
/// same names: change both together.
abstract final class WidgetKeys {
  /// bool: a song is loaded (else "Nothing playing").
  static const hasTrack = 'offbeat_has_track';
  static const title = 'offbeat_title';
  static const artist = 'offbeat_artist';

  /// String: absolute path of the square PNG thumbnail
  /// ([WidgetSizes.artwork] px), or empty.
  static const artwork = 'offbeat_artwork';

  /// bool: playing (the button shows pause).
  static const playing = 'offbeat_playing';

  /// int: progress in thousandths (0–1000), or -1 when not shown.
  static const progress = 'offbeat_progress';

  /// String: `#AARRGGBB`.
  static const accent = 'offbeat_accent';
  static const accentLight = 'offbeat_accent_light';
  static const onAccent = 'offbeat_on_accent';

  /// bool: Studio mode.
  static const studio = 'offbeat_studio';

  /// int: how many up-next songs follow (0–3).
  static const upNextCount = 'offbeat_up_next_count';

  /// int: the process that wrote [playing]. A widget drawn by another
  /// process (the app was killed since) shows the song paused: nothing
  /// plays once the process is gone.
  static const processId = 'offbeat_pid';

  /// Strings of up-next song [index] (0–2): title, artist, thumbnail path
  /// ([WidgetSizes.upNextArtwork] px) or empty.
  static String upNextTitle(int index) => 'offbeat_up_next_${index}_title';
  static String upNextArtist(int index) => 'offbeat_up_next_${index}_artist';
  static String upNextArtwork(int index) => 'offbeat_up_next_${index}_artwork';
}

/// Thumbnail sizes in pixels: the largest picture each draws at 3×.
abstract final class WidgetSizes {
  /// The wide widget's 142 dp sleeve (also the small and large ones' 64 dp).
  static const artwork = 432;

  /// The large widget's 36 dp up-next sleeves.
  static const upNextArtwork = 108;
}

/// `#AARRGGBB` for an ARGB [value].
String widgetColor(int value) =>
    '#${(value & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase()}';
