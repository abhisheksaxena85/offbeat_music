import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../../history/domain/play_source.dart';
import '../../settings/domain/eq_settings.dart';
import '../domain/audio_focus.dart';
import '../domain/crossfade.dart';
import '../domain/eq_band_mapping.dart';
import '../domain/loudness.dart';
import '../domain/playback_engine.dart';
import '../domain/sound_effects.dart';
import '../domain/source_availability.dart';
import '../domain/transport_rules.dart';
import 'cast_engine.dart';
import 'crossfade_engine.dart';
import 'media_items.dart';
import 'playback_failure.dart';
import 'sleep_timer.dart';

/// The app's audio handler (ADR-006, WI-024): the only code that drives the
/// [PlaybackEngine], and what the UI, the media notification, the lock
/// screen and headset buttons talk to.
///
/// Everything the UI needs comes from the streams of [BaseAudioHandler]:
/// [playbackState] (playing, processing state, position, queue index,
/// repeat, shuffle), [queue] and [mediaItem] (the current item); items that
/// could not be played are reported on [failures].
///
/// - Queue: [setQueue] (with a start item and position, a play order to
///   restore and where the queue was started from, [queueSource]),
///   [updateQueue]; [updateMediaItem] shows a queued song's new tags
///   (WI-046). Edits without a break in playback
///   (WI-025): [playNext], [addToQueue], [moveUpNext], [removeQueueItemAt],
///   [clearUpNext]; with shuffle on they keep the shuffled order and place
///   added items in it (play next: right after the current item; add: at
///   the end). Queue changes (a new queue, an edit, a stall rebuild) run one
///   at a time, in the order they were asked for.
///   Items whose file cannot be opened are left out before the queue reaches
///   the engine ([SourceAvailability]; just_audio stalls on a missing file
///   after the first item) and reported on [failures]; [queue] holds the
///   playable items only.
/// - Transport: [play], [pause], [seek], [stop], [skipToNext],
///   [skipToPrevious] (restarts the item after 3 s, see [TransportRules]),
///   [skipToQueueItem], [playFromIndex]. Skips follow the play order
///   (shuffled or not) and wrap around only with repeat all.
/// - Modes: [setRepeatMode] (off, all, one), [setShuffleMode].
/// - Gapless: the engine plays the whole queue as one playlist; the handler
///   issues no command when one item runs into the next.
/// - Failures while playing (a file gone after the queue was set, a file
///   the engine cannot decode): the item is reported on [failures] and
///   skipped (in play order, wrapping with repeat all); when every item has
///   failed in a row, or nothing follows, playback pauses with an error
///   state.
/// - Stalls (BUG-002): just_audio reports nothing for a file deleted after
///   the queue was set; it stays loading or buffering once it prepares that
///   item, or reports it only after about 3 s per file. When playback has
///   made no progress for [stallLimit] (loading or buffering, also across
///   items, e.g. one slow engine error after another) while the current or
///   next item is a local file, the handler checks the queue again
///   ([SourceAvailability]). Items that are gone are left out:
///   the playlist is rebuilt at the same item and position (or, when the
///   current item is gone, at the start of the next playable one in play
///   order), keeping the shuffle order and repeat mode, each gone item is
///   reported once on [failures] (not again when the engine-error skip
///   already reported it), and playback goes on as it was (playing
///   or paused). When nothing playable follows, playback stops with an
///   error state. When every item is still there (a slow file), nothing is
///   skipped; the handler looks again after another [stallLimit].
/// - Seeks always complete (WI-025): every seek, skip and jump the handler
///   makes completes when the engine has moved, or when the playlist it was
///   made in is replaced or released ([setQueue], the stall rebuild,
///   [stop], [dispose]), with no error. just_audio never answers a seek
///   into a file deleted after the queue was set once the watchdog releases
///   that player; [playbackState] then already holds where playback really
///   is.
/// - Interruptions ([AudioFocus], Android conventions plus the user's
///   [InterruptionPreferences]): a call or other short interruption pauses
///   and, with "Resume after a call" on, plays again when it ends (only if
///   it was what paused playback); another app taking the audio for good
///   pauses without resuming; a duck request (Android 7 and older; newer
///   versions duck the app themselves) plays at [duckedVolume] until it
///   ends; headphones going away pause, with "Pause when headphones
///   disconnect" on. Play, pause or stop by the user cancel a pending
///   resume.
/// - Equalizer (WI-041, ADR-006): [applyEqualizer] plays an [EqSettings]
///   curve on the device's own equalizer ([DeviceEqualizer], Android's
///   `AndroidEqualizer` in the player's audio pipeline), read at the
///   device's band frequencies ([EqBandMapping]); [equalizerMapping] tells
///   the screen how the device's bands sit in the seven-slot layout.
/// - Effects (WI-058, ADR-011): [applyEffects] turns Bass boost and Wider
///   stereo on or off ([DeviceEffects]: Android's `BassBoost` and
///   `Virtualizer` on each player's audio session), only those the phone
///   has ([availableEffects]); with crossfade, on both players.
/// - Playback settings (WI-042, ADR-006), set by `playbackSettingsSync`:
///   [setSpeed] (0.5–2.0, pitch kept; [playbackState] carries it, so
///   positions move at that speed); [setNormaliseVolume]: each item's
///   ReplayGain tags ([Loudness]: the album gain while an album plays in
///   order, else the track gain; clipped at the peak) turn the volume down,
///   or the device's loudness enhancer ([DeviceLoudness]) up; [setGapless]:
///   off, the engine pauses for [songGap] when one item ends into the next
///   (not on a skip, a jump or repeat one), while [playbackState] stays
///   playing with speed 0; play, pause, stop, a seek, a skip, a new queue,
///   an interruption or headphones going away end the pause (a seek or skip
///   plays on at once).
/// - Crossfade (WI-043, ADR-006): given a [secondPlayer], the handler
///   builds a [CrossfadeEngine] around both players and drives it as its
///   one engine (the queue, transport, stall and gap rules above stay as
///   they are); [setCrossfade] turns it on with a fade length or off. Off,
///   the second player holds nothing and the queue stays exactly gapless.
///   Both players get the same speed and equalizer; the gain and loudness
///   boost follow the current item, which moves to the incoming song when
///   its fade starts. During a fade (owner decisions 2026-12-02): a skip,
///   seek or picked item ends it at once (the outgoing song goes silent
///   over 150 ms) and applies to the incoming song; pause holds it, play
///   goes on with it; removing the incoming song ([removeQueueItemAt])
///   cancels it, the outgoing song becoming the current one again; other
///   queue edits leave it alone. With gapless on, the next track of the
///   same album plays gaplessly instead of fading.
class OffbeatAudioHandler extends BaseAudioHandler {
  OffbeatAudioHandler(
    PlaybackEngine engine,
    this._availability, {
    required AudioFocus focus,
    required this._preferences,
    DeviceEqualizer? equalizer,
    DeviceLoudness? loudness,
    DeviceEffects? effects,
    CrossfadePlayer? secondPlayer,
    this.stallLimit = defaultStallLimit,
    this.songGap = defaultSongGap,
    Timer Function(Duration duration, void Function() callback)? timer,
    DateTime Function()? now,
  }) : _startTimer = timer ?? Timer.new,
       _firstEngine = engine,
       _firstEqualizer = equalizer,
       _firstLoudness = loudness,
       _firstEffects = effects,
       _crossfade = secondPlayer == null
           ? null
           : CrossfadeEngine(
               CrossfadePlayer(
                 engine,
                 equalizer: equalizer,
                 loudness: loudness,
                 effects: effects,
               ),
               secondPlayer,
               timer: timer,
               now: now,
             ) {
    sleepTimer = SleepTimer(
      playbackStates: playbackState.stream,
      playbackState: () => playbackState.value,
      trackLength: () => _engine.snapshot.duration ?? mediaItem.value?.duration,
      pause: pause,
      seek: seek,
      setVolume: _setSleepVolume,
      timer: _startTimer,
      now: now,
    );
    _crossfade?.gaplessBetween = _playsGapless;
    _listenTo(_engine);
    _focusSubscriptions = [
      focus.interruptions.listen(_onInterruption),
      focus.becomingNoisy.listen((_) => _onBecomingNoisy()),
    ];
    _publish(_engine.snapshot);
  }

  /// Output level while another app's short sound plays over the music
  /// (close to Android's own ducking).
  static const duckedVolume = 0.2;

  /// How long the engine may load or buffer a local file before the handler
  /// checks whether a queued file is gone (BUG-002), so that a stall on a
  /// deleted file lasts at most about 4 s: this, plus the check and the
  /// reload (0.1–0.5 s). Present files never got near it: on the API 37
  /// emulator, 10 files in five formats (3 and 10 minutes) loaded, sought
  /// and joined in at most 0.55 s idle and 1.9 s with the device fully
  /// busy (BUG-002 work item, §7). Too short a limit would only cost an
  /// extra check: a file that is still there is never skipped.
  static const defaultStallLimit = Duration(milliseconds: 3500);

  /// See [defaultStallLimit]; tests pass a fake timer instead of waiting.
  final Duration stallLimit;

  /// The pause between songs with gapless off (WI-042): two seconds, the
  /// usual pause between tracks on a CD.
  static const defaultSongGap = Duration(seconds: 2);

  /// See [defaultSongGap].
  final Duration songGap;

  /// Playback speed limits (S-51, WI-042); [setSpeed] keeps within them.
  static const minSpeed = 0.5;
  static const maxSpeed = 2.0;
  final Timer Function(Duration, void Function()) _startTimer;

  /// The sleep timer (WI-038): it lives with the handler, so it keeps
  /// running with the app in the background.
  late final SleepTimer sleepTimer;

  /// The sleep timer's fade-out level, whether another app's sound is
  /// ducking the music and the current item's normalised gain (WI-042);
  /// the engine plays at their product.
  double _sleepVolume = 1;
  bool _ducked = false;
  NormalisedGain _gain = NormalisedGain.unity;

  double get _outputVolume =>
      _sleepVolume * (_ducked ? duckedVolume : 1) * _gain.volume;

  /// The playback settings (WI-042) as last set.
  double _speed = 1;
  bool _normalise = false;
  bool _gapless = true;

  /// The device's loudness enhancer; null where there is none (tests that
  /// do not need one). With crossfade, the active player's.
  DeviceLoudness? get _loudness =>
      _crossfade == null ? _firstLoudness : _crossfade.loudness;
  final DeviceLoudness? _firstLoudness;

  /// The boost the loudness enhancer was last given.
  double _boostDb = 0;

  /// Runs while the engine pauses between songs (gapless off).
  Timer? _gapTimer;

  /// Whether the engine plays, or pauses between songs on its way to the
  /// next (gapless off).
  bool get _playing => _engine.snapshot.playing || _gapTimer != null;

  Future<void> _setSleepVolume(double volume) {
    _sleepVolume = volume.clamp(0, 1).toDouble();
    return _engine.setVolume(_outputVolume);
  }

  /// The engine the handler drives: the Cast receiver's while casting
  /// (WI-062), else the [CrossfadeEngine] when there is a second player,
  /// else the one player.
  PlaybackEngine get _engine => _remote ?? _localEngine;

  /// The phone's own engine (see [_engine]).
  PlaybackEngine get _localEngine => _crossfade ?? _firstEngine;

  /// The Cast receiver's engine while casting (WI-062, ADR-013); null when
  /// the phone plays.
  CastEngine? _remote;
  StreamSubscription<NotCastable>? _notCastableSubscription;

  /// Whether the queue plays on a Cast receiver now (WI-062).
  bool get isCasting => _remote != null;
  final PlaybackEngine _firstEngine;

  /// Both players as one engine (WI-043); null without a second player.
  final CrossfadeEngine? _crossfade;
  final SourceAvailability _availability;

  /// The device's equalizer; null where there is none (tests that do not
  /// need one). With crossfade, both players' as one.
  DeviceEqualizer? get _equalizer =>
      _crossfade == null ? _firstEqualizer : _crossfade.equalizer;
  final DeviceEqualizer? _firstEqualizer;

  /// The device's Bass boost and Wider stereo; null where there are none
  /// (tests that do not need them). With crossfade, both players' as one.
  DeviceEffects? get _effects =>
      _crossfade == null ? _firstEffects : _crossfade.effects;
  final DeviceEffects? _firstEffects;

  /// The mapping for [_equalizer], made once its bands are known.
  Future<EqBandMapping>? _equalizerMapping;

  /// The equalizer state asked for last, and the one the device has (null
  /// while unknown).
  EqSettings? _eqWanted;
  EqSettings? _eqApplied;

  /// The last equalizer change sent to the device; the next runs after it.
  Future<void> _eqTail = Future<void>.value();
  final InterruptionPreferences _preferences;
  // Not final: they follow the engine when casting starts and ends (WI-062).
  late StreamSubscription<EngineSnapshot> _subscription;
  late StreamSubscription<int> _autoAdvanceSubscription;
  late final List<StreamSubscription<Object?>> _focusSubscriptions;

  /// Playback was paused by a short interruption and may resume at its end.
  bool _resumeAfterInterruption = false;
  final _failures = StreamController<PlaybackFailure>.broadcast();

  EngineRepeat _repeat = EngineRepeat.off;
  bool _shuffle = false;

  /// Items that failed one after another, without a playable one between.
  int _failedInARow = 0;

  /// The item whose failure was handled last, until another item loads; a
  /// second report of it is ignored.
  int? _failedIndex;

  /// Runs out [stallLimit] after playback stopped making progress (see
  /// [_isStuck]); not started again while it stays stuck, even when the
  /// engine moves from one item to another (one slow engine error after
  /// another is still one stall).
  Timer? _stallTimer;
  bool _stallCheckRunning = false;

  /// The playlist is being rebuilt; engine errors about the one it replaces
  /// are ignored.
  bool _rebuilding = false;

  /// Queue indices the engine-error skip already reported for this queue;
  /// the stall check does not report them again.
  final _reportedByEngine = <int>{};

  /// Changes whenever the queue is replaced, so a stall check that was
  /// running meanwhile leaves the new queue alone.
  int _queueVersion = 0;

  /// The last queue change asked for; the next one runs after it
  /// ([_serially]).
  Future<void> _queueTail = Future<void>.value();

  /// An edit is running: the engine states it sends meanwhile (indices
  /// moving) are published once, when it is done.
  bool _editing = false;

  /// Completed whenever the handler replaces or releases the engine's
  /// playlist; seeks still waiting for the engine complete with it (see
  /// [_seekEngine]).
  Completer<void> _playlistReleased = Completer<void>();

  /// Items the engine could not play, in the order they failed.
  Stream<PlaybackFailure> get failures => _failures.stream;

  /// Queue indices in the order they play (shuffled or not). It changes only
  /// with the queue or the shuffle mode, and each change is followed by a
  /// new [playbackState], so readers look again on each state (the Up Next
  /// list, WI-025). Between a new [queue] and that state it may still be the
  /// previous queue's order.
  List<int> get playOrder => _engine.playOrder;

  /// Where the queue was started from (WI-055): an album, an artist, a
  /// playlist, Liked songs or other. Every new queue sets it ([setQueue];
  /// [PlaySource.other] for [updateQueue] and for [playNext] / [addToQueue]
  /// into an empty queue); edits (play next, add, move, remove, Clear),
  /// shuffle, repeat and stall rebuilds keep it. It changes before the new
  /// [queue] is published, so a reader of [queue] or [mediaItem] sees the
  /// new queue's source.
  PlaySource get queueSource => _queueSource;
  PlaySource _queueSource = PlaySource.other;

  /// Replaces the queue with [items] and stops at [startIndex], at
  /// [startPosition], paused. With shuffle on, the play order starts there.
  ///
  /// Items whose file cannot be opened are left out of [queue] and reported
  /// on [failures] (`PlaybackFailureCause.notOpenable`, index in [items]).
  /// When the start item is one of them, the queue stops at the next
  /// playable item (after the last, the first), at zero. When none is
  /// playable, the queue is empty and an error state is published.
  ///
  /// With shuffle on, [playOrder] (indices of [items] in the order to play,
  /// each once) is used instead of a new shuffled order, e.g. to restore the
  /// last session (WI-025); it is ignored with shuffle off or when it is not
  /// such a list.
  ///
  /// [source] becomes [queueSource] (WI-055).
  ///
  /// Throws (and keeps the current queue) an [ArgumentError] when an item
  /// has no playable URI (see [OffbeatMediaItems.sourceOf]) and a
  /// [RangeError] when [startIndex] is outside [items] (an empty queue takes
  /// 0 only).
  Future<void> setQueue(
    List<MediaItem> items, {
    int startIndex = 0,
    Duration startPosition = Duration.zero,
    List<int>? playOrder,
    PlaySource source = PlaySource.other,
  }) async {
    final sources = [
      for (final item in items) OffbeatMediaItems.sourceOf(item),
    ];
    if (items.isEmpty) {
      RangeError.checkValueInInterval(startIndex, 0, 0, 'startIndex');
    } else {
      RangeError.checkValidIndex(startIndex, items, 'startIndex');
    }
    _queueVersion++;
    _endSongGap();
    await _serially(
      () async => _replaceQueue(
        items,
        sources,
        await _openable(sources),
        startIndex: startIndex,
        startPosition: startPosition,
        playOrder: playOrder,
        source: source,
      ),
    );
  }

  /// [setQueue] once the files are checked ([openable]), inside
  /// [_serially].
  Future<void> _replaceQueue(
    List<MediaItem> items,
    List<Uri> sources,
    List<bool> openable, {
    int startIndex = 0,
    Duration startPosition = Duration.zero,
    List<int>? playOrder,
    required PlaySource source,
  }) async {
    final kept = [
      for (var i = 0; i < items.length; i++)
        if (openable[i]) i,
    ];
    final start = kept.contains(startIndex)
        ? startIndex
        : kept.firstWhere(
            (i) => i > startIndex,
            orElse: () => kept.firstOrNull ?? -1,
          );

    final newIndex = {for (var k = 0; k < kept.length; k++) kept[k]: k};
    final order = _shuffle && _isOrderOf(playOrder, items.length)
        ? [for (final i in playOrder!) ?newIndex[i]]
        : null;

    _queueVersion++;
    _stopStallWatch();
    _reportedByEngine.clear();
    _queueSource = source;
    queue.add(List.unmodifiable([for (final i in kept) items[i]]));
    _clearFailures();
    final pendingSeeks = _detachPendingSeeks();
    try {
      await _engine.setSources(
        [for (final i in kept) sources[i]],
        index: kept.isEmpty ? 0 : kept.indexOf(start),
        position: start != startIndex || startPosition < Duration.zero
            ? Duration.zero
            : startPosition,
        playOrder: order,
      );
      _publish(_engine.snapshot);
    } finally {
      pendingSeeks.complete();
    }

    for (var i = 0; i < items.length; i++) {
      if (openable[i] || _failures.isClosed) continue;
      _failures.add(
        PlaybackFailure(
          index: i,
          item: items[i],
          cause: PlaybackFailureCause.notOpenable,
          skipped: kept.isNotEmpty,
        ),
      );
    }
    if (items.isNotEmpty && kept.isEmpty) {
      _publishError(message: 'No item in the queue can be opened');
    }
  }

  /// One answer per source. When the check itself fails, every source counts
  /// as openable: playback is tried, and a source the engine cannot play is
  /// still reported and skipped while playing.
  Future<List<bool>> _openable(List<Uri> sources) async {
    try {
      return await _availability.canOpen(sources);
    } on Object {
      return List.filled(sources.length, true);
    }
  }

  /// Replaces the queue with [items] and stops at the first one, paused.
  @override
  Future<void> updateQueue(List<MediaItem> items) => setQueue(items);

  /// Shows [item] in place of every queue item with its id (WI-046: a tag
  /// edit of a queued song): in [queue] and, when it is the current item, in
  /// [mediaItem] (Now Playing, the media notification, the lock screen).
  /// Playback is not touched: the item plays the same file. Nothing happens
  /// when no queued item has its id.
  @override
  Future<void> updateMediaItem(MediaItem item) => _serially(() async {
    final items = queue.value;
    if (!items.any((queued) => queued.id == item.id)) return;
    queue.add(
      List.unmodifiable([
        for (final queued in items) queued.id == item.id ? item : queued,
      ]),
    );
    _publish(_engine.snapshot);
    // `MediaItem ==` compares ids only, so [_publish] keeps the old one.
    if (mediaItem.value?.id == item.id) mediaItem.add(item);
  });

  /// Puts [items] right after the current item, in the queue and in play
  /// order (with shuffle on too), so they play next, in the given order.
  /// Playback goes on without a break. With an empty queue, the same as
  /// [setQueue].
  ///
  /// Items whose file cannot be opened are left out and reported on
  /// [failures] (`notOpenable`, index in [items]). Throws an
  /// [ArgumentError] when an item has no playable URI.
  Future<void> playNext(List<MediaItem> items) => _add(items, next: true);

  /// Puts [items] at the end of the queue (with shuffle on, at the end of
  /// the play order). Otherwise as [playNext].
  Future<void> addToQueue(List<MediaItem> items) => _add(items, next: false);

  Future<void> _add(List<MediaItem> items, {required bool next}) async {
    final sources = [
      for (final item in items) OffbeatMediaItems.sourceOf(item),
    ];
    if (items.isEmpty) return;
    await _serially(() async {
      final openable = await _openable(sources);
      if (queue.value.isEmpty) {
        _queueVersion++;
        await _replaceQueue(items, sources, openable, source: PlaySource.other);
        return;
      }
      final kept = [
        for (var i = 0; i < items.length; i++)
          if (openable[i]) i,
      ];
      if (kept.isNotEmpty) {
        final old = queue.value;
        final current = _engine.snapshot.index;
        final at = next ? (current ?? -1) + 1 : old.length;
        final count = kept.length;
        List<int>? order;
        if (_shuffle) {
          final shifted = [
            for (final i in _engine.playOrder) i >= at ? i + count : i,
          ];
          final added = [for (var k = 0; k < count; k++) at + k];
          final after = next && current != null
              ? shifted.indexOf(current) + 1
              : shifted.length;
          order = [...shifted.take(after), ...added, ...shifted.skip(after)];
        }
        await _edit(() async {
          await _engine.insertSources(at, [
            for (final i in kept) sources[i],
          ], playOrder: order);
          _remapIndices((i) => i >= at ? i + count : i);
          queue.add(
            List.unmodifiable([
              ...old.take(at),
              for (final i in kept) items[i],
              ...old.skip(at),
            ]),
          );
        });
      }
      for (var i = 0; i < items.length; i++) {
        if (openable[i] || _failures.isClosed) continue;
        _failures.add(
          PlaybackFailure(
            index: i,
            item: items[i],
            cause: PlaybackFailureCause.notOpenable,
            skipped: true,
            message: 'Not added: the file cannot be opened',
          ),
        );
      }
    });
  }

  /// Moves the item at [from] in the Up Next list to [to] (positions as
  /// [TransportRules.upNextIn] lists them: what plays after the current
  /// item, in play order, wrapping with repeat all), without a break in
  /// playback. With shuffle on only the play order changes; with shuffle
  /// off the queue order does (play order is queue order).
  ///
  /// Throws a [RangeError] when [from] or [to] is outside the Up Next list.
  Future<void> moveUpNext(int from, int to) => _serially(() async {
    final current = _engine.snapshot.index;
    final items = queue.value;
    final order = _engine.playOrder;
    final wrap = _repeat == EngineRepeat.all;
    final upNext = current == null || current >= items.length
        ? const <int>[]
        : TransportRules.upNextIn(order, current, wrap: wrap);
    RangeError.checkValidIndex(from, upNext, 'from');
    RangeError.checkValidIndex(to, upNext, 'to');
    if (from == to) return;
    final moving = upNext[from];
    final moved = [...upNext]
      ..removeAt(from)
      ..insert(to, moving);
    final at = order.indexOf(current!);
    final afterCount = order.length - 1 - at;
    var newOrder = wrap
        ? [...moved.skip(afterCount), current, ...moved.take(afterCount)]
        : [...order.take(at), current, ...moved];

    if (_shuffle) {
      await _edit(() => _engine.setPlayOrder(newOrder));
      return;
    }
    if (wrap) {
      // Repeat all plays the order round and round: of its rotations, take
      // the one that is the queue with only [moving] moved (the others keep
      // their queue order), so one engine move does it.
      var start = 0;
      for (var p = 0; p < newOrder.length; p++) {
        if (newOrder[p] == moving) continue;
        if (newOrder[start] == moving || newOrder[p] < newOrder[start]) {
          start = p;
        }
      }
      newOrder = [...newOrder.skip(start), ...newOrder.take(start)];
    }
    final target = newOrder.indexOf(moving);
    await _edit(() async {
      await _engine.moveSource(moving, target);
      final position = {
        for (var p = 0; p < newOrder.length; p++) newOrder[p]: p,
      };
      _remapIndices((i) => position[i]);
      queue.add(List.unmodifiable([for (final i in newOrder) items[i]]));
    });
  });

  /// Removes the queue item at [index] (not the current one) without a
  /// break in playback. During a crossfade the incoming song is the current
  /// one; removing it cancels the fade (WI-043): the outgoing song becomes
  /// the current one again and plays on, and the song that now follows
  /// comes after it.
  ///
  /// Throws a [RangeError] when [index] is outside the queue and an
  /// [ArgumentError] when it is the current item (outside a fade that can
  /// be cancelled).
  @override
  Future<void> removeQueueItemAt(int index) => _serially(() async {
    final items = queue.value;
    RangeError.checkValidIndex(index, items, 'index');
    if (index == _engine.snapshot.index &&
        !(_crossfade?.canRevertFade ?? false)) {
      throw ArgumentError.value(index, 'index', 'is the current item');
    }
    int? shift(int i) => i == index ? null : (i > index ? i - 1 : i);
    await _edit(() async {
      await _engine.removeSources(
        index,
        index + 1,
        playOrder: _shuffle
            ? [for (final i in _engine.playOrder) ?shift(i)]
            : null,
      );
      _remapIndices(shift);
      queue.add(List.unmodifiable([...items]..removeAt(index)));
    });
  });

  /// Removes every item except the current one ("Clear" in Studio's Up
  /// Next), without a break in playback. Does nothing when nothing is
  /// current.
  Future<void> clearUpNext() => _serially(() async {
    final items = queue.value;
    final current = _engine.snapshot.index;
    if (current == null || current >= items.length || items.length == 1) {
      return;
    }
    await _edit(() async {
      if (current + 1 < items.length) {
        await _engine.removeSources(
          current + 1,
          items.length,
          playOrder: _shuffle
              ? [
                  for (final i in _engine.playOrder)
                    if (i <= current) i,
                ]
              : null,
        );
      }
      if (current > 0) {
        await _engine.removeSources(
          0,
          current,
          playOrder: _shuffle ? const [0] : null,
        );
      }
      _remapIndices((i) => i == current ? 0 : null);
      queue.add(List.unmodifiable([items[current]]));
    });
  });

  /// Runs [action] after every queue change asked for before it (a new
  /// queue, an edit, a stall rebuild), so they never interleave and apply in
  /// the order they were asked for: the turn is taken when this is called,
  /// and the files a change brings are checked inside its turn (else a short
  /// check, e.g. one song added, would overtake a long one, e.g. an album
  /// set just before it).
  Future<T> _serially<T>(Future<T> Function() action) {
    final result = _queueTail.then((_) => action());
    _queueTail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Runs one queue edit: the queue version moves on (a stall check that
  /// was running leaves the edited queue alone), engine states are held
  /// back until [change] is done, then the state is published once.
  Future<void> _edit(Future<void> Function() change) async {
    _queueVersion++;
    _editing = true;
    try {
      await change();
    } finally {
      _editing = false;
      _publish(_engine.snapshot);
    }
  }

  /// Gives the queue indices the handler keeps (items already reported,
  /// the item whose failure was handled last) their place after an edit;
  /// null drops one.
  void _remapIndices(int? Function(int index) newIndex) {
    final reported = {for (final i in _reportedByEngine) ?newIndex(i)};
    _reportedByEngine
      ..clear()
      ..addAll(reported);
    final failed = _failedIndex;
    _failedIndex = failed == null ? null : newIndex(failed);
  }

  static bool _isOrderOf(List<int>? order, int length) {
    if (order == null || order.length != length) return false;
    final seen = List.filled(length, false);
    for (final i in order) {
      if (i < 0 || i >= length || seen[i]) return false;
      seen[i] = true;
    }
    return true;
  }

  /// Plays from where the queue stands. After the end of the queue (repeat
  /// off), plays it again from the first item in play order. After the
  /// handler gave up on items that failed, tries them again.
  @override
  Future<void> play() async {
    _resumeAfterInterruption = false;
    _endSongGap();
    if (queue.value.isEmpty) return;
    if (playbackState.value.processingState == AudioProcessingState.error) {
      _clearFailures();
    }
    if (_engine.snapshot.processing == EngineProcessing.completed) {
      final order = _engine.playOrder;
      if (order.isNotEmpty) {
        await _seekEngine(Duration.zero, index: order.first);
      }
    }
    await _engine.play();
  }

  @override
  Future<void> pause() async {
    _resumeAfterInterruption = false;
    _endSongGap();
    await _engine.pause();
  }

  /// Stops playback and releases the decoder; a seek still waiting for the
  /// engine completes.
  @override
  Future<void> stop() async {
    _resumeAfterInterruption = false;
    _endSongGap();
    final pendingSeeks = _detachPendingSeeks();
    try {
      await _engine.stop();
    } finally {
      pendingSeeks.complete();
    }
  }

  /// Moves within the current item; [position] is kept between zero and the
  /// item's length (when known). Always completes, without an error, once
  /// the engine has moved or its playlist was replaced (see the class
  /// documentation).
  @override
  Future<void> seek(Duration position) async {
    if (_engine.snapshot.index == null) return;
    var target = position < Duration.zero ? Duration.zero : position;
    final length = _engine.snapshot.duration ?? mediaItem.value?.duration;
    if (length != null && target > length) target = length;
    final resume = _endSongGap();
    await _seekEngine(target);
    if (resume) await _engine.play();
  }

  /// Goes to the start of the next item in play order. On the last one:
  /// the first with repeat all, else nothing.
  @override
  Future<void> skipToNext() async {
    final current = _engine.snapshot.index;
    if (current == null) return;
    final next = TransportRules.nextIn(
      _engine.playOrder,
      current,
      wrap: TransportRules.skipsWrap(_repeat),
    );
    if (next == null) return;
    final resume = _endSongGap();
    await _seekEngine(Duration.zero, index: next);
    if (resume) await _engine.play();
  }

  /// Restarts the current item when more than 3 s have played, else goes to
  /// the start of the item before it in play order. On the first item: the
  /// last with repeat all, else restarts it.
  @override
  Future<void> skipToPrevious() async {
    final current = _engine.snapshot.index;
    if (current == null) return;
    final resume = _endSongGap();
    if (TransportRules.previousRestarts(_engine.position)) {
      await _seekEngine(Duration.zero);
    } else {
      final previous = TransportRules.previousIn(
        _engine.playOrder,
        current,
        wrap: TransportRules.skipsWrap(_repeat),
      );
      await _seekEngine(Duration.zero, index: previous ?? current);
    }
    if (resume) await _engine.play();
  }

  /// Goes to the start of the queue item at [index], keeping play or pause.
  ///
  /// Throws a [RangeError] when [index] is outside the queue.
  @override
  Future<void> skipToQueueItem(int index) async {
    RangeError.checkValidIndex(index, queue.value, 'index');
    final resume = _endSongGap();
    await _seekEngine(Duration.zero, index: index);
    if (resume) await _engine.play();
  }

  /// Plays the queue from the start of the item at [index].
  ///
  /// Throws a [RangeError] when [index] is outside the queue.
  Future<void> playFromIndex(int index) async {
    await skipToQueueItem(index);
    _clearFailures();
    await _engine.play();
  }

  /// Off, all or one. [AudioServiceRepeatMode.group] counts as all (the app
  /// has no groups).
  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    _repeat = switch (repeatMode) {
      AudioServiceRepeatMode.none => EngineRepeat.off,
      AudioServiceRepeatMode.one => EngineRepeat.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group => EngineRepeat.all,
    };
    await _engine.setRepeat(_repeat);
    _publish(_engine.snapshot);
  }

  /// On or off; turning it on keeps the current item and shuffles the rest
  /// after it. [AudioServiceShuffleMode.group] counts as on.
  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    _shuffle = shuffleMode != AudioServiceShuffleMode.none;
    await _engine.setShuffle(_shuffle);
    _publish(_engine.snapshot);
  }

  /// The app was swiped away from the recent apps: music that is playing
  /// goes on (the notification stays); otherwise the service stops.
  @override
  Future<void> onTaskRemoved() async {
    if (!_playing) await stop();
  }

  /// Plays at [speed] (1.0 = normal), kept within [minSpeed]…[maxSpeed]
  /// (WI-042); the pitch stays.
  @override
  Future<void> setSpeed(double speed) async {
    final next = speed.isNaN ? 1.0 : speed.clamp(minSpeed, maxSpeed).toDouble();
    if (next == _speed) return;
    _speed = next;
    await _engine.setSpeed(next);
    _publish(_engine.snapshot);
  }

  /// "Normalise volume" (WI-042): on, each item plays at its ReplayGain
  /// ([Loudness]); off, as recorded.
  Future<void> setNormaliseVolume(bool enabled) async {
    if (enabled == _normalise) return;
    _normalise = enabled;
    await _applyGain();
  }

  /// "Gapless playback" (WI-042): off, the engine pauses for [songGap]
  /// when an item ends into the next. Turning it on ends a pause under way.
  Future<void> setGapless(bool enabled) async {
    if (enabled == _gapless) return;
    _gapless = enabled;
    _crossfade?.replan();
    if (enabled && _endSongGap()) await _engine.play();
  }

  /// With gapless on, the next track of the same album plays gaplessly
  /// instead of crossfading (WI-043, [Crossfade.playsGapless]).
  bool _playsGapless(int from, int to) {
    final items = queue.value;
    if (from < 0 || to < 0 || from >= items.length || to >= items.length) {
      return false;
    }
    return Crossfade.playsGapless(
      gapless: _gapless,
      from: OffbeatMediaItems.albumPlaceOf(items[from]),
      to: OffbeatMediaItems.albumPlaceOf(items[to]),
    );
  }

  /// Whether there is a second player for crossfade (WI-043).
  bool get hasCrossfade => _crossfade != null;

  /// The crossfade length, or null while crossfade is off (WI-043).
  Duration? get crossfade => _crossfade?.length;

  /// Turns crossfade on with fades of [length] (kept within 1–12 s), or off
  /// with null or zero (WI-043). Does nothing without a second player.
  Future<void> setCrossfade(Duration? length) async {
    await _crossfade?.setLength(length);
  }

  /// The gain the current item plays at: its ReplayGain while normalise is
  /// on (the album gain while an album plays in order), else none.
  NormalisedGain get _wantedGain {
    if (!_normalise) return NormalisedGain.unity;
    return Loudness.of(
      OffbeatMediaItems.replayGainOf(mediaItem.value),
      preferAlbum: _queueSource.kind == PlaySourceKind.album && !_shuffle,
    );
  }

  /// Sends the current item's gain to the engine's volume and the loudness
  /// enhancer when it changed. A boost the device refuses is dropped (the
  /// next change tries again).
  Future<void> _applyGain() async {
    final gain = _wantedGain;
    if (gain == _gain) return;
    final volumeChanged = gain.volume != _gain.volume;
    _gain = gain;
    final loudness = _loudness;
    if (loudness != null && gain.boostDb != _boostDb) {
      _boostDb = gain.boostDb;
      try {
        await loudness.setBoost(gain.boostDb);
      } on Object {
        _boostDb = -1; // Unknown: sent again with the next gain.
      }
    }
    if (volumeChanged) await _engine.setVolume(_outputVolume);
  }

  /// The engine moved on by itself to [index]: with gapless off, it pauses
  /// at the start of that item for [songGap], then plays.
  void _onAutoAdvance(int index) {
    if (_gapless || songGap <= Duration.zero || isCasting) return;
    if (_repeat == EngineRepeat.one) return;
    _gapTimer?.cancel();
    _gapTimer = _startTimer(songGap, () {
      _gapTimer = null;
      unawaited(_engine.play());
    });
    unawaited(_engine.pause());
    unawaited(_seekEngine(Duration.zero, index: index));
  }

  /// Ends a pause between songs, if one is under way; true when there was
  /// one (playback was on its way to the next song).
  bool _endSongGap() {
    final timer = _gapTimer;
    if (timer == null) return false;
    timer.cancel();
    _gapTimer = null;
    return true;
  }

  /// Whether there is a device equalizer to drive (none in tests that do
  /// not give one).
  bool get hasEqualizer => _equalizer != null;

  /// How the device's equalizer bands sit in the seven-slot layout (WI-041),
  /// once the player has loaded audio for the first time (Android makes its
  /// equalizer with the audio session); null when there is no device
  /// equalizer. Fails when the device has none to give; the next read asks
  /// again.
  Future<EqBandMapping>? get equalizerMapping {
    final equalizer = _equalizer;
    if (equalizer == null) return null;
    return _equalizerMapping ??= _mappingOf(equalizer);
  }

  Future<EqBandMapping> _mappingOf(DeviceEqualizer equalizer) {
    final mapping = equalizer.info.then(EqBandMapping.new);
    mapping
        .then<void>(
          (_) {},
          onError: (Object _) {
            if (identical(_equalizerMapping, mapping)) _equalizerMapping = null;
          },
        )
        .ignore();
    return mapping;
  }

  /// Plays [settings] on the device's equalizer (WI-041): when it is on,
  /// its seven-slot curve on the device's bands
  /// ([EqBandMapping.playedGains]: a preset read at the device's
  /// frequencies, a curve set by hand slot by slot), then the equalizer
  /// turned on; when it is
  /// off, the equalizer is turned off (the device keeps its gains).
  ///
  /// Turning it on waits until the device's bands are known
  /// ([equalizerMapping]); turning it off does not. Changes reach the device
  /// one at a time, in the order asked; a change replaced by a later one
  /// before it got there is dropped. Completes when this change is applied
  /// or dropped; fails when the device refuses it (the next change tries
  /// again). Does nothing without a device equalizer.
  Future<void> applyEqualizer(EqSettings settings) async {
    final equalizer = _equalizer;
    if (equalizer == null) return;
    _eqWanted = settings;
    final mapping = settings.enabled ? await equalizerMapping! : null;
    if (!identical(settings, _eqWanted)) return;
    final change = _eqTail.then(
      (_) => _applyEqualizer(equalizer, settings, mapping),
    );
    _eqTail = change.catchError((Object _) {});
    await change;
  }

  Future<void> _applyEqualizer(
    DeviceEqualizer equalizer,
    EqSettings settings,
    EqBandMapping? mapping,
  ) async {
    if (!identical(settings, _eqWanted) || settings == _eqApplied) return;
    // Until this change is done, the device's state is not known.
    _eqApplied = null;
    if (mapping != null) {
      await equalizer.setGains(
        mapping.playedGains(
          settings.gainsDb,
          preset: settings.presetId != null,
        ),
      );
    }
    await equalizer.setEnabled(settings.enabled);
    _eqApplied = settings;
  }

  /// The effects this phone can play (WI-058); none without device effects.
  /// Fails when the phone cannot be asked; the next read asks again.
  Future<Set<SoundEffect>> get availableEffects =>
      _effects?.available ?? Future.value(const {});

  /// Turns the effects in [on] that the phone has on, and every other one
  /// off (WI-058); with crossfade, on both players. Fails when the device
  /// refuses (the next call tries again). Does nothing without device
  /// effects.
  Future<void> applyEffects(Set<SoundEffect> on) async {
    final effects = _effects;
    if (effects == null) return;
    final played = on.isEmpty
        ? const <SoundEffect>{}
        : on.intersection(await effects.available);
    await effects.apply(played);
  }

  /// Stops listening to the engine and releases it; a seek still waiting
  /// for the engine completes.
  Future<void> dispose() async {
    _endSongGap();
    await _autoAdvanceSubscription.cancel();
    await sleepTimer.dispose();
    _stopStallWatch();
    _detachPendingSeeks().complete();
    await _subscription.cancel();
    for (final subscription in _focusSubscriptions) {
      await subscription.cancel();
    }
    await _notCastableSubscription?.cancel();
    await _failures.close();
    final remote = _remote;
    _remote = null;
    await remote?.dispose();
    await _engine.dispose();
  }

  void _listenTo(PlaybackEngine engine) {
    _subscription = engine.snapshots.listen(_publish, onError: _onEngineError);
    _autoAdvanceSubscription = engine.autoAdvances.listen(_onAutoAdvance);
  }

  Future<void> _stopListening() async {
    await _subscription.cancel();
    await _autoAdvanceSubscription.cancel();
  }

  /// Casting starts (WI-062, ADR-013): the phone pauses and [remote] takes
  /// the queue at the current item and position, with the same play order,
  /// shuffle, repeat and speed; it plays when the phone was playing. From
  /// then on every control (play, pause, seek, next, previous, a queue item,
  /// shuffle, repeat, queue edits) goes to [remote], and [playbackState]
  /// (so the notification and lock screen) shows what the receiver does.
  /// While casting, audio focus, unplugged headphones, ducking, normalised
  /// volume, crossfade and the pause between songs do not apply.
  ///
  /// Songs [remote] cannot play are reported on [failures]
  /// (`PlaybackFailureCause.notCastable`). Casting already: the receiver
  /// before hands its place over to [remote].
  Future<void> castTo(CastEngine remote) => _serially(() async {
    final from = _engine;
    final snapshot = from.snapshot;
    final index = snapshot.index;
    final position = from.position;
    final order = from.playOrder;
    final playing = _playing;
    _resumeAfterInterruption = false;
    _endSongGap();
    _stopStallWatch();
    final pendingSeeks = _detachPendingSeeks();
    try {
      await _stopListening();
      final previous = _remote;
      if (previous == null) {
        await from.pause();
      } else {
        await _notCastableSubscription?.cancel();
        await previous.dispose();
      }
      _remote = remote;
      _listenTo(remote);
      _notCastableSubscription = remote.notCastable.listen(_onNotCastable);
      _clearFailures();
      await remote.setRepeat(_repeat);
      await remote.setShuffle(_shuffle);
      await remote.setSpeed(_speed);
      final items = queue.value;
      if (items.isNotEmpty && index != null && index < items.length) {
        await remote.setSources(
          [for (final item in items) OffbeatMediaItems.sourceOf(item)],
          index: index,
          position: position,
          playOrder: _shuffle ? order : null,
        );
        if (playing) await remote.play();
      }
      // An error state the receiver's engine just caused (nothing in the
      // queue it can play) stays until its next state.
      if (playbackState.value.processingState != AudioProcessingState.error) {
        _publish(remote.snapshot);
      }
    } finally {
      pendingSeeks.complete();
    }
  });

  /// Casting ends (WI-062): the phone takes the queue back at the item and
  /// position the receiver was at, with its play order, paused. The
  /// receiver is left as it is (the cast session's end stops it).
  Future<void> endCast() => _serially(() async {
    final remote = _remote;
    if (remote == null) return;
    final snapshot = remote.snapshot;
    final index = snapshot.index;
    final position = remote.position;
    final order = remote.playOrder;
    final pendingSeeks = _detachPendingSeeks();
    try {
      await _stopListening();
      await _notCastableSubscription?.cancel();
      _notCastableSubscription = null;
      _remote = null;
      await remote.dispose();
      final local = _localEngine;
      _listenTo(local);
      _clearFailures();
      await local.setRepeat(_repeat);
      await local.setShuffle(_shuffle);
      final items = queue.value;
      if (items.isNotEmpty && index != null && index < items.length) {
        await local.setSources(
          [for (final item in items) OffbeatMediaItems.sourceOf(item)],
          index: index,
          position: position,
          playOrder: _shuffle ? order : null,
        );
      }
      await local.setVolume(_outputVolume);
      _publish(local.snapshot);
    } finally {
      pendingSeeks.complete();
    }
  });

  /// A song the receiver cannot play was passed over (or nothing castable
  /// is left): reported once, with an error state when playback stopped.
  void _onNotCastable(NotCastable event) {
    final items = queue.value;
    if (event.index < 0 || event.index >= items.length || _failures.isClosed) {
      return;
    }
    _failures.add(
      PlaybackFailure(
        index: event.index,
        item: items[event.index],
        cause: PlaybackFailureCause.notCastable,
        skipped: event.skipped,
        message: 'The Cast device cannot play this format',
      ),
    );
    if (!event.skipped) {
      _publishError(message: 'Nothing left the Cast device can play');
    }
  }

  /// Seeks the engine. Completes when the engine has moved, or when the
  /// playlist the seek was made in is replaced or released
  /// ([_detachPendingSeeks]), whichever comes first; an error the engine
  /// reports for a seek after that is dropped. (just_audio 0.10.6 never
  /// answers a seek into a file deleted after the queue was set once the
  /// stall watchdog releases that player: BUG-002 follow-up, WI-025.)
  Future<void> _seekEngine(Duration position, {int? index}) => Future.any([
    _engine.seek(position, index: index),
    _playlistReleased.future,
  ]);

  /// Called when the handler starts replacing or releasing the engine's
  /// playlist: seeks made from now on wait for the new one, and the seeks
  /// still waiting for the old one complete when the returned completer is
  /// completed. Callers complete it once the new playlist (or the stopped
  /// state) is published, so whoever awaited a seek reads where playback
  /// really is.
  Completer<void> _detachPendingSeeks() {
    final pending = _playlistReleased;
    _playlistReleased = Completer<void>();
    return pending;
  }

  void _publish(EngineSnapshot snapshot) {
    if (_editing) return; // Published once the edit is done (see [_edit]).
    if (snapshot.processing == EngineProcessing.ready &&
        snapshot.index != _failedIndex) {
      _clearFailures();
    }
    final inGap = _gapTimer != null;
    final playing = snapshot.playing || inGap;
    final items = queue.value;
    final index = snapshot.index;
    final current = index != null && index >= 0 && index < items.length
        ? items[index]
        : null;
    playbackState.add(
      PlaybackState(
        processingState: AudioProcessingState.values.byName(
          snapshot.processing.name,
        ),
        playing: playing,
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        // Still between songs (gapless off): the position stands.
        speed: inGap ? 0 : _speed,
        systemActions: const {MediaAction.seek},
        updatePosition: snapshot.updatePosition,
        updateTime: snapshot.updateTime,
        bufferedPosition: snapshot.bufferedPosition,
        // just_audio keeps index 0 for an empty playlist.
        queueIndex: current == null ? null : index,
        repeatMode: switch (_repeat) {
          EngineRepeat.off => AudioServiceRepeatMode.none,
          EngineRepeat.all => AudioServiceRepeatMode.all,
          EngineRepeat.one => AudioServiceRepeatMode.one,
        },
        shuffleMode: _shuffle
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
    if (mediaItem.value != current) mediaItem.add(current);
    unawaited(_applyGain());
    _watchForStall(snapshot);
  }

  /// Whether playback is stuck in [snapshot]: the engine is loading or
  /// buffering a queue item (or idle while it should play, between an
  /// engine error and the skip past it), and that item or the next one is a
  /// local file.
  bool _isStuck(EngineSnapshot snapshot) {
    final waiting = switch (snapshot.processing) {
      EngineProcessing.loading || EngineProcessing.buffering => true,
      EngineProcessing.idle => snapshot.playing,
      EngineProcessing.ready || EngineProcessing.completed => false,
    };
    final index = snapshot.index;
    final items = queue.value;
    if (!waiting || index == null || index < 0 || index >= items.length) {
      return false;
    }
    bool local(int i) => switch (OffbeatMediaItems.sourceOf(items[i]).scheme) {
      'file' || 'content' => true,
      _ => false,
    };
    final next = TransportRules.nextIn(
      _engine.playOrder,
      index,
      wrap: _repeat == EngineRepeat.all,
    );
    return local(index) || (next != null && next < items.length && local(next));
  }

  /// Starts the stall timer when playback gets stuck and stops it when it
  /// makes progress again.
  void _watchForStall(EngineSnapshot snapshot) {
    if (!_isStuck(snapshot)) {
      _stopStallWatch();
    } else if (_stallTimer == null) {
      _startStallWatch();
    }
  }

  void _startStallWatch() {
    _stallTimer?.cancel();
    _stallTimer = _startTimer(stallLimit, () {
      if (_stallCheckRunning) {
        // A check is still running; look again after another limit.
        _startStallWatch();
      } else {
        unawaited(_checkStall());
      }
    });
  }

  void _stopStallWatch() {
    _stallTimer?.cancel();
    _stallTimer = null;
  }

  /// Playback has been stuck for [stallLimit]: checks the queue again and
  /// leaves out the items that are gone. A present file is never skipped.
  Future<void> _checkStall() async {
    _stallCheckRunning = true;
    try {
      final version = _queueVersion;
      final items = queue.value;
      final sources = [
        for (final item in items) OffbeatMediaItems.sourceOf(item),
      ];
      final List<bool> openable;
      try {
        openable = await _availability.canOpen(sources);
      } on Object {
        return; // Cannot tell: nothing is skipped, looked at again later.
      }
      if (openable.every((ok) => ok)) return;
      await _serially(() async {
        // Checked again in turn: a queue change asked for meanwhile has run.
        if (_failures.isClosed ||
            version != _queueVersion ||
            !_isStuck(_engine.snapshot)) {
          return;
        }
        await _rebuildWithout(items, sources, openable);
      });
    } finally {
      _stallCheckRunning = false;
      if (!_failures.isClosed) {
        // Still stuck (a slow file, or the rebuilt playlist is loading):
        // a new limit from now; otherwise the watch stops.
        _isStuck(_engine.snapshot) ? _startStallWatch() : _stopStallWatch();
      }
    }
  }

  /// Gives the engine [items] without the ones [openable] marks as gone, at
  /// the same logical place: the current item and position when it is
  /// still there, else the start of the next playable item in play order
  /// (wrapping with repeat all). The play order of the kept items stays the
  /// same. Reports each gone item once (not again when the engine-error
  /// skip already reported it); playback goes on as it was, or
  /// stops with an error state when nothing playable follows.
  Future<void> _rebuildWithout(
    List<MediaItem> items,
    List<Uri> sources,
    List<bool> openable,
  ) async {
    final snapshot = _engine.snapshot;
    final current = snapshot.index!;
    final order = _engine.playOrder;
    int? target;
    var position = Duration.zero;
    if (openable[current]) {
      target = current;
      position = _engine.position;
    } else {
      final wrap = _repeat == EngineRepeat.all;
      var at = current;
      while (true) {
        final next = TransportRules.nextIn(order, at, wrap: wrap);
        if (next == null || next == current) break;
        if (next < openable.length && openable[next]) {
          target = next;
          break;
        }
        at = next;
      }
    }

    final kept = [
      for (var i = 0; i < items.length; i++)
        if (openable[i]) i,
    ];
    final newIndex = {for (var k = 0; k < kept.length; k++) kept[k]: k};
    final newOrder = [for (final i in order) ?newIndex[i]];
    final goesOn = target != null;

    final alreadyReported = {..._reportedByEngine};
    final pendingSeeks = _detachPendingSeeks();
    try {
      _queueVersion++;
      _stopStallWatch();
      _reportedByEngine.clear();
      queue.add(List.unmodifiable([for (final i in kept) items[i]]));
      _clearFailures();
      _rebuilding = true;
      try {
        // Releases the stuck player first: just_audio would otherwise take
        // the new sources only once its retries on the gone file run out
        // (about 3 s on the API 37 emulator, BUG-002 §7).
        await _engine.stop();
        await _engine.setSources(
          [for (final i in kept) sources[i]],
          index: goesOn ? newIndex[target]! : newOrder.firstOrNull ?? 0,
          position: position,
          playOrder: _shuffle ? newOrder : null,
        );
      } finally {
        _rebuilding = false;
      }
      _publish(_engine.snapshot);

      for (var i = 0; i < items.length; i++) {
        if (openable[i] || alreadyReported.contains(i) || _failures.isClosed) {
          continue;
        }
        _failures.add(
          PlaybackFailure(
            index: i,
            item: items[i],
            cause: PlaybackFailureCause.notOpenable,
            skipped: goesOn,
            message: 'Gone after the queue was set (playback stalled)',
          ),
        );
      }
      if (!goesOn) {
        _publishError(
          message: kept.isEmpty
              ? 'No item in the queue can be opened'
              : 'Nothing after the current item can be opened',
        );
      } else if (snapshot.playing) {
        await _engine.play();
      }
    } finally {
      // Seeks made into the stuck playlist complete now, after the new one
      // is published (and playing again when it was).
      pendingSeeks.complete();
    }
  }

  void _onInterruption(AudioInterruption interruption) {
    // The phone's audio focus is not the receiver's (WI-062).
    if (isCasting) return;
    final playing = _playing;
    if (interruption.begin && interruption.kind != InterruptionKind.duck) {
      _endSongGap();
    }
    if (interruption.begin) {
      switch (interruption.kind) {
        case InterruptionKind.duck:
          _ducked = true;
          unawaited(_engine.setVolume(_outputVolume));
        case InterruptionKind.pause:
          if (playing) {
            _resumeAfterInterruption = true;
            unawaited(_engine.pause());
          }
        case InterruptionKind.unknown:
          _resumeAfterInterruption = false;
          if (playing) unawaited(_engine.pause());
      }
      return;
    }
    switch (interruption.kind) {
      case InterruptionKind.duck:
        _ducked = false;
        unawaited(_engine.setVolume(_outputVolume));
      case InterruptionKind.pause:
        final resume = _resumeAfterInterruption && _preferences.resumeAfterCall;
        _resumeAfterInterruption = false;
        if (resume && queue.value.isNotEmpty) unawaited(_engine.play());
      case InterruptionKind.unknown:
        _resumeAfterInterruption = false;
    }
  }

  void _onBecomingNoisy() {
    if (!_preferences.pauseOnHeadphonesDisconnect || isCasting) return;
    _resumeAfterInterruption = false;
    final playing = _playing;
    _endSongGap();
    if (playing) unawaited(_engine.pause());
  }

  void _clearFailures() {
    _failedInARow = 0;
    _failedIndex = null;
  }

  void _onEngineError(Object error, StackTrace stackTrace) {
    if (_rebuilding) return; // About the playlist being replaced.
    final engineError = error is PlaybackEngineException ? error : null;
    final index = engineError?.index ?? _engine.snapshot.index;
    final items = queue.value;
    if (index == null || index < 0 || index >= items.length) {
      _publishError(
        code: engineError?.code,
        message: engineError?.message ?? error.toString(),
      );
      return;
    }
    if (index == _failedIndex) return;
    _failedIndex = index;
    _reportedByEngine.add(index);
    _failedInARow++;
    // Not from inside the engine's event: the engine may still be sending it
    // (just_audio defers its own skip on errors the same way).
    unawaited(
      Future.microtask(
        () => _skipPast(index, items[index], engineError, error),
      ),
    );
  }

  Future<void> _skipPast(
    int index,
    MediaItem item,
    PlaybackEngineException? engineError,
    Object error,
  ) async {
    final next = _failedInARow >= queue.value.length
        ? null
        : TransportRules.nextIn(
            _engine.playOrder,
            index,
            wrap: _repeat == EngineRepeat.all,
          );
    if (_failures.isClosed) return;
    _failures.add(
      PlaybackFailure(
        index: index,
        item: item,
        cause: PlaybackFailureCause.playbackError,
        skipped: next != null,
        code: engineError?.code,
        message: engineError?.message ?? error.toString(),
      ),
    );
    if (next != null) {
      await _seekEngine(Duration.zero, index: next);
      return;
    }
    await _engine.pause();
    _publishError(
      code: engineError?.code,
      message: engineError?.message ?? error.toString(),
    );
  }

  /// Shows the error in [playbackState] until the next engine state.
  void _publishError({int? code, required String message}) {
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
        playing: false,
        errorCode: code,
        errorMessage: message,
      ),
    );
  }
}
