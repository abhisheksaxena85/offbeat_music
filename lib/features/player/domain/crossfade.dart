import 'dart:math' as math;

/// The rules of a crossfade (ADR-006, WI-043): the equal-power volume
/// curves and when a fade starts. Pure Dart; `CrossfadeEngine` plays them
/// on two players.
abstract final class Crossfade {
  /// The lengths the S-51 slider offers (`SettingsLimits.crossfade*`).
  static const minLength = Duration(seconds: 1);
  static const maxLength = Duration(seconds: 12);

  /// How long before the end of the outgoing song the fade is over, so that
  /// player never runs into the song after it while still audible.
  static const endMargin = Duration(milliseconds: 100);

  /// The incoming song's volume [t] of the way through a fade (0…1):
  /// sin(t·π/2). With [fadeOut] the summed power stays 1, so the blend
  /// does not dip in the middle as a straight ramp does.
  static double fadeIn(double t) => math.sin(_unit(t) * math.pi / 2);

  /// The outgoing song's volume [t] of the way through a fade: cos(t·π/2).
  static double fadeOut(double t) => math.cos(_unit(t) * math.pi / 2);

  static double _unit(double t) => t.isNaN ? 0 : t.clamp(0, 1).toDouble();

  /// Whether the item at [from] runs gaplessly into the one at [to]
  /// instead of fading (owner rule, WI-043): with [gapless] on, when [to] is
  /// the next track of the same album (same album, same disc, the next
  /// track number). False when either place is unknown.
  static bool playsGapless({
    required bool gapless,
    required AlbumPlace? from,
    required AlbumPlace? to,
  }) =>
      gapless &&
      from != null &&
      to != null &&
      from.album == to.album &&
      from.disc == to.disc &&
      to.track == from.track + 1;

  /// [length] kept within [minLength]…[maxLength].
  static Duration clampLength(Duration length) => length < minLength
      ? minLength
      : (length > maxLength ? maxLength : length);

  /// When the fade out of the current song starts and how long it lasts,
  /// in real time, for a song of [duration] at [position], played at
  /// [speed], with fades of [length].
  ///
  /// The fade ends [endMargin] before the song does. A song too short for
  /// the full length fades over half its (real) length. Past the point a
  /// full fade would start (e.g. after a seek near the end), the fade starts
  /// at once over the time left. Null when there is no time for a fade of
  /// at least [minLength].
  static CrossfadePlan? plan({
    required Duration position,
    required Duration duration,
    required double speed,
    required Duration length,
  }) {
    if (speed <= 0 || speed.isNaN) return null;
    Duration real(Duration media) =>
        Duration(microseconds: (media.inMicroseconds / speed).round());
    final songLength = real(duration);
    final half = Duration(microseconds: songLength.inMicroseconds ~/ 2);
    final fade = length > half ? half : length;
    if (fade < minLength) return null;
    final left = real(duration - position) - endMargin;
    if (left < minLength) return null;
    if (left >= fade) return CrossfadePlan(startIn: left - fade, length: fade);
    return CrossfadePlan(startIn: Duration.zero, length: left);
  }
}

/// Where a track sits in its album ([Crossfade.playsGapless]): the album's
/// id, the disc number (null when untagged) and the track number.
typedef AlbumPlace = ({String album, int? disc, int track});

/// A crossfade to come: it starts in [startIn] and lasts [length] (both
/// real time).
final class CrossfadePlan {
  const CrossfadePlan({required this.startIn, required this.length});

  final Duration startIn;
  final Duration length;

  @override
  bool operator ==(Object other) =>
      other is CrossfadePlan &&
      other.startIn == startIn &&
      other.length == length;

  @override
  int get hashCode => Object.hash(startIn, length);

  @override
  String toString() => 'CrossfadePlan(in $startIn, over $length)';
}
