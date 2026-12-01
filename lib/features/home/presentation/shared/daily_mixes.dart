import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../library/domain/library_listings.dart';
import '../../../library/domain/library_sort.dart';
import '../../../library/domain/track.dart';

// Studio Home's "Daily mixes" (S-10, WI-031; FEAT-002 A6: made on the phone
// from the local library, nothing leaves it).
//
// How a day's mixes are made ([dailyMixes]):
//
// 1. A library of fewer than [MixRules.minLibraryTracks] tracks gets no
//    mixes (Home hides the section).
// 2. Genre mixes: tracks are grouped by genre (case and Latin accents
//    folded, as the Library sorts; no genre tag: no group). A genre with at
//    least [MixRules.minGenreTracks] tracks can have a mix; the genres played
//    most come first (then the larger, then A to Z), up to [MixRules.maxMixes].
// 3. Library mixes: while fewer than [MixRules.maxMixes] and at least
//    [MixRules.tracksPerMix] tracks are in no mix yet, a "Daily mix n" is made
//    from those tracks (an untagged library still gets its mixes).
// 4. Every mix has exactly [MixRules.tracksPerMix] different tracks. A genre
//    mix takes them from its genre; a genre smaller than that is topped up,
//    first from tracks outside every genre mix and not in an earlier mix,
//    then from the rest of the library.
// 5. Tracks are drawn at random, weighted by plays (weight 1 + √plays, so a
//    favourite is likely but never certain, and unplayed tracks still turn
//    up), with tracks not in an earlier mix preferred. The "random" numbers
//    are a hash of the day, the mix and the track id: the same day and
//    library always give the same mixes, the order the tracks arrive in does
//    not matter, and a track added during the day does not reshuffle the
//    others' numbers. Plays are counted up to the start of the day
//    (`LibraryListings.trackPlays`), so listening does not change the day's
//    mixes either.
// 6. The tracks of a mix are then put in an order drawn the same way.

/// The numbers behind [dailyMixes] (WI-031 scope: up to 6 mixes, 25 tracks
/// each, none below 30 tracks).
abstract final class MixRules {
  /// Mixes on Home at most.
  static const int maxMixes = 6;

  /// Tracks in every mix.
  static const int tracksPerMix = 25;

  /// Fewer tracks than this in the library: no mixes.
  static const int minLibraryTracks = 30;

  /// Tracks a genre needs for a mix of its own.
  static const int minGenreTracks = 10;

  /// Artists a mix names ([DailyMix.leadArtists]).
  static const int leadArtists = 3;
}

/// What a mix is made from.
sealed class DailyMixKind {
  const DailyMixKind();
}

/// A mix of one genre ("Jazz mix").
final class GenreMixKind extends DailyMixKind {
  const GenreMixKind(this.genre);

  /// The genre as most of its tracks spell it.
  final String genre;

  @override
  bool operator ==(Object other) =>
      other is GenreMixKind && other.genre == genre;

  @override
  int get hashCode => genre.hashCode;

  @override
  String toString() => 'GenreMixKind($genre)';
}

/// A mix of the library's tracks in no genre mix ("Daily mix 1").
final class LibraryMixKind extends DailyMixKind {
  const LibraryMixKind(this.number);

  /// 1, 2, … among the day's library mixes.
  final int number;

  @override
  bool operator ==(Object other) =>
      other is LibraryMixKind && other.number == number;

  @override
  int get hashCode => number.hashCode;

  @override
  String toString() => 'LibraryMixKind($number)';
}

/// One of the day's mixes.
@immutable
final class DailyMix {
  const DailyMix({
    required this.id,
    required this.kind,
    required this.tracks,
    required this.leadArtists,
  });

  /// Stable for the same genre or number: `genre:<folded genre>` or
  /// `library:<n>`.
  final String id;

  final DailyMixKind kind;

  /// [MixRules.tracksPerMix] different tracks, in play order.
  final List<Track> tracks;

  /// The artists with the most tracks in the mix (then A to Z), at most
  /// [MixRules.leadArtists].
  final List<String> leadArtists;

  /// The length of the mix.
  Duration get duration =>
      tracks.fold(Duration.zero, (total, track) => total + track.duration);

  @override
  bool operator ==(Object other) =>
      other is DailyMix &&
      other.id == id &&
      other.kind == kind &&
      listEquals(other.tracks, tracks) &&
      listEquals(other.leadArtists, leadArtists);

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    Object.hashAll(tracks),
    Object.hashAll(leadArtists),
  );

  @override
  String toString() => 'DailyMix($id, ${tracks.length} tracks)';
}

/// The mixes for [day] (its local calendar date; the time is ignored) from
/// [library]: every track with its plays before that day. See the comment
/// at the top of this file for the rules.
List<DailyMix> dailyMixes(List<TrackPlays> library, DateTime day) {
  // One entry per track id (the first, should a list repeat one), in id
  // order so ties come out the same whatever order the library arrives in.
  final byId = <String, TrackPlays>{};
  for (final entry in library) {
    byId.putIfAbsent(entry.track.id.value, () => entry);
  }
  if (byId.length < MixRules.minLibraryTracks) return const [];
  final tracks = byId.values.toList()
    ..sort((a, b) => a.track.id.value.compareTo(b.track.id.value));

  final dayKey =
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  final genres = _genreGroups(tracks).take(MixRules.maxMixes).toList();
  final inGenreMixes = {
    for (final group in genres)
      for (final entry in group.tracks) entry.track.id.value,
  };
  final used = <String>{};
  final mixes = <DailyMix>[];

  for (final group in genres) {
    final id = 'genre:${group.key}';
    final draw = _Draw(dayKey, id);
    final picked = draw.best(group.tracks, used, MixRules.tracksPerMix);
    if (picked.length < MixRules.tracksPerMix) {
      final pickedIds = {for (final entry in picked) entry.track.id.value};
      final rest = [
        for (final entry in tracks)
          if (!pickedIds.contains(entry.track.id.value)) entry,
      ];
      // Outside every genre mix and unused first, then anything left.
      rest.sort((a, b) => _compareTopUp(a, b, draw, used, inGenreMixes));
      picked.addAll(rest.take(MixRules.tracksPerMix - picked.length));
    }
    mixes.add(_mix(id, GenreMixKind(group.name), picked, draw, used));
  }

  var number = 0;
  while (mixes.length < MixRules.maxMixes) {
    final unused = [
      for (final entry in tracks)
        if (!used.contains(entry.track.id.value)) entry,
    ];
    if (unused.length < MixRules.tracksPerMix) break;
    number++;
    final id = 'library:$number';
    final draw = _Draw(dayKey, id);
    final picked = draw.best(unused, used, MixRules.tracksPerMix);
    mixes.add(_mix(id, LibraryMixKind(number), picked, draw, used));
  }
  return List.unmodifiable(mixes);
}

/// The mix [id] of [picked]: put in its play order, its tracks marked
/// [used].
DailyMix _mix(
  String id,
  DailyMixKind kind,
  List<TrackPlays> picked,
  _Draw draw,
  Set<String> used,
) {
  final ordered = [for (final entry in picked) entry.track]
    ..sort((a, b) {
      final byKey = draw
          .orderKey(b.id.value)
          .compareTo(draw.orderKey(a.id.value));
      return byKey != 0 ? byKey : a.id.value.compareTo(b.id.value);
    });
  used.addAll(ordered.map((track) => track.id.value));
  return DailyMix(
    id: id,
    kind: kind,
    tracks: List.unmodifiable(ordered),
    leadArtists: List.unmodifiable(_leadArtists(ordered)),
  );
}

/// Top-up order for a small genre's mix: tracks outside every genre mix
/// and not used yet, then other unused ones, then the rest; by draw within
/// each.
int _compareTopUp(
  TrackPlays a,
  TrackPlays b,
  _Draw draw,
  Set<String> used,
  Set<String> inGenreMixes,
) {
  int tier(TrackPlays entry) {
    final id = entry.track.id.value;
    if (used.contains(id)) return 2;
    return inGenreMixes.contains(id) ? 1 : 0;
  }

  final byTier = tier(a).compareTo(tier(b));
  return byTier != 0 ? byTier : draw.compare(a, b);
}

/// The [MixRules.leadArtists] artists with the most tracks in [tracks].
List<String> _leadArtists(List<Track> tracks) {
  final counts = <String, int>{};
  for (final track in tracks) {
    counts.update(track.artist, (n) => n + 1, ifAbsent: () => 1);
  }
  final artists = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : compareText(a, b);
    });
  return artists.take(MixRules.leadArtists).toList();
}

/// A genre's tracks ([_genreGroups]).
final class _GenreGroup {
  _GenreGroup(this.key);

  /// The folded genre ([sortKeyOf]).
  final String key;
  final List<TrackPlays> tracks = [];
  final Map<String, int> spellings = {};
  int plays = 0;

  /// The spelling most of the tracks use (then [compareText] order).
  String get name {
    final names = spellings.keys.toList()
      ..sort((a, b) {
        final byCount = spellings[b]!.compareTo(spellings[a]!);
        return byCount != 0 ? byCount : compareText(a, b);
      });
    return names.first;
  }
}

/// The genres that can have a mix, most played first, then the larger,
/// then A to Z.
List<_GenreGroup> _genreGroups(List<TrackPlays> tracks) {
  final groups = <String, _GenreGroup>{};
  for (final entry in tracks) {
    final genre = entry.track.genre?.trim();
    if (genre == null || genre.isEmpty) continue;
    final group = groups.putIfAbsent(
      sortKeyOf(genre),
      () => _GenreGroup(sortKeyOf(genre)),
    );
    group.tracks.add(entry);
    group.plays += entry.plays;
    group.spellings.update(genre, (n) => n + 1, ifAbsent: () => 1);
  }
  return groups.values
      .where((group) => group.tracks.length >= MixRules.minGenreTracks)
      .toList()
    ..sort((a, b) {
      final byPlays = b.plays.compareTo(a.plays);
      if (byPlays != 0) return byPlays;
      final bySize = b.tracks.length.compareTo(a.tracks.length);
      return bySize != 0 ? bySize : a.key.compareTo(b.key);
    });
}

/// The day's draw for one mix: a number per track from a hash of the day,
/// the mix and the track id (no state, so order and other tracks do not
/// matter).
final class _Draw {
  _Draw(this.dayKey, this.mixId);

  final String dayKey;
  final String mixId;

  // Each key is hashed once per mix, not on every comparison of a sort.
  final Map<String, double> _pickKeys = {};
  final Map<String, double> _orderKeys = {};

  /// Weighted draw key (Efraimidis–Spirakis, as log u / w): larger wins.
  /// Weight 1 + √plays.
  double pickKey(TrackPlays entry) => _pickKeys[entry.track.id.value] ??=
      math.log(_unit('$dayKey|$mixId|pick|${entry.track.id.value}')) /
      (1 + math.sqrt(entry.plays));

  /// Unweighted key for the play order.
  double orderKey(String trackId) =>
      _orderKeys[trackId] ??= _unit('$dayKey|$mixId|order|$trackId');

  /// Larger [pickKey] first, then id.
  int compare(TrackPlays a, TrackPlays b) {
    final byKey = pickKey(b).compareTo(pickKey(a));
    return byKey != 0 ? byKey : a.track.id.value.compareTo(b.track.id.value);
  }

  /// Up to [count] of [pool]: tracks not in [used] first, by [compare].
  List<TrackPlays> best(List<TrackPlays> pool, Set<String> used, int count) {
    final sorted = [...pool]
      ..sort((a, b) {
        final aUsed = used.contains(a.track.id.value) ? 1 : 0;
        final bUsed = used.contains(b.track.id.value) ? 1 : 0;
        return aUsed != bUsed ? aUsed - bUsed : compare(a, b);
      });
    return sorted.take(count).toList();
  }
}

/// A number in (0, 1) from [text]: FNV-1a (32 bit) over its UTF-8 bytes,
/// then MurmurHash3's finaliser to spread the bits. 32-bit arithmetic kept
/// exact on every platform ([_mul32]).
double _unit(String text) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(text)) {
    hash = _mul32(hash ^ byte, 0x01000193);
  }
  hash ^= hash >>> 16;
  hash = _mul32(hash, 0x85ebca6b);
  hash ^= hash >>> 13;
  hash = _mul32(hash, 0xc2b2ae35);
  hash ^= hash >>> 16;
  return (hash + 0.5) / 4294967296.0;
}

/// [a] × [b] modulo 2³², both 32-bit, without products above 2⁵³.
int _mul32(int a, int b) {
  final low = (a & 0xffff) * b;
  final high = (((a >>> 16) * b) & 0xffff) << 16;
  return (low + high) & 0xffffffff;
}
