import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/playback_providers.dart';
import '../../domain/lyric_lines.dart';
import 'now_playing_controller.dart';

part 'lyrics_controller.g.dart';

// The shared Lyrics controller (S-33; WI-037): Simple's and Studio's Lyrics
// tab show the same lines through these providers; Studio's layout adds
// "Share lines". The lines come from the track's file or its `.lrc`
// (`trackLyricsProvider`, WI-022) through Now Playing's
// `nowPlayingLyricsProvider`.

/// The current track's lyrics for the Lyrics tab: null while they load.
@riverpod
LyricLines? lyricsLines(Ref ref) => ref.watch(nowPlayingLyricsProvider).value;

/// The line sung now (synced lyrics only): the last line started at the
/// position; null before the first line, for plain lyrics and without
/// lyrics. Changes only when the line does, not on every tick.
@riverpod
int? lyricsCurrentLine(Ref ref) {
  final lines = ref.watch(lyricsLinesProvider);
  if (lines == null || !lines.synced) return null;
  return ref.watch(
    nowPlayingProgressProvider.select((p) => lines.currentIndex(p.position)),
  );
}

/// The commands the Lyrics tab gives.
final class LyricsActions {
  const LyricsActions(this._ref);

  final Ref _ref;

  /// Plays from the start of [line] (a synced line; others do nothing).
  Future<void> seekTo(LyricLine line) async {
    final at = line.at;
    if (at == null) return;
    await _ref.read(playerControlsProvider).seek(at);
  }
}

@Riverpod(keepAlive: true)
LyricsActions lyricsActions(Ref ref) => LyricsActions(ref);

/// The lines picked for the lyric share card (Studio's Lyrics tab, WI-049),
/// by index: a long press picks or unpicks a line, and once one is picked a
/// tap does too. Empty again when the lyrics change (another song).
/// At most [LyricsSelection.maxLines]; a pick beyond that is refused.
@riverpod
class LyricsSelection extends _$LyricsSelection {
  /// The most lines a share card holds.
  static const int maxLines = 6;

  @override
  Set<int> build() {
    ref.watch(lyricsLinesProvider);
    return const {};
  }

  /// Picks line [i], or unpicks it when it is picked. Returns false when
  /// the pick was refused (already [maxLines] picked, or a break).
  bool toggle(int i) {
    final lines = ref.read(lyricsLinesProvider);
    if (state.contains(i)) {
      state = {...state}..remove(i);
      return true;
    }
    if (lines == null ||
        i < 0 ||
        i >= lines.lines.length ||
        lines.lines[i].text.isEmpty ||
        state.length >= maxLines) {
      return false;
    }
    state = {...state, i};
    return true;
  }

  /// Unpicks every line.
  void clear() => state = const {};
}
