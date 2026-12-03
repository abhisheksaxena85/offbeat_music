import 'dart:async';

import '../domain/crossfade.dart';
import '../domain/eq_band_mapping.dart';
import '../domain/loudness.dart';
import '../domain/playback_engine.dart';
import '../domain/sound_effects.dart';
import '../domain/transport_rules.dart';

/// One player with its own audio effects (Android makes effects per audio
/// session, so each player needs its own equalizer, loudness enhancer and
/// Bass boost / Wider stereo, WI-058).
final class CrossfadePlayer {
  const CrossfadePlayer(
    this.engine, {
    this.equalizer,
    this.loudness,
    this.effects,
  });

  final PlaybackEngine engine;
  final DeviceEqualizer? equalizer;
  final DeviceLoudness? loudness;
  final DeviceEffects? effects;
}

/// Crossfade (ADR-006, WI-043): two players behind one [PlaybackEngine],
/// so `OffbeatAudioHandler`, which builds and owns it, keeps driving one
/// engine.
///
/// - Off ([setLength] null, the default): the second player holds nothing
///   and every command goes to the active player alone; the queue plays as
///   one gapless playlist, exactly as without this class.
/// - On: the standby player holds the same playlist (every queue change,
///   play order, repeat and shuffle mode is copied to it) and waits, paused
///   at volume 0, at the start of the item that plays next ("preload
///   next"). When the active item is [Crossfade.plan]'s fade length from
///   its end, the standby starts at volume 0 and the two swap roles at once
///   (the hand-over): [snapshot], [snapshots], [position], [playOrder] and
///   [autoAdvances] follow the incoming player from then on, so the
///   handler's metadata and position move to the next item. Over the fade,
///   the incoming volume rises along [Crossfade.fadeIn] and the outgoing
///   one falls along [Crossfade.fadeOut]; then the outgoing player pauses
///   and becomes the standby, preloaded with the item after.
/// - No fade with repeat one, after the last item with repeat off, when the
///   standby is not at the next item (still loading, or it failed: the
///   active player then runs into it gaplessly and reports it), when the
///   item is too short ([Crossfade.plan]), or when [gaplessBetween] says
///   the two items join gaplessly (consecutive album tracks).
/// - Both players get the same speed, equalizer ([equalizer]) and effects
///   ([effects], WI-058), so whichever player becomes active plays them; each
///   keeps its own volume and loudness boost through a fade, so the
///   outgoing song keeps its normalised gain while the handler sets the
///   incoming song's ([setVolume] and [loudness] go to the active player;
///   at the hand-over the incoming player starts from the outgoing one's
///   values, so nothing changes there until the handler sets new ones).
///
/// During a fade (owner decisions 2026-12-02, WI-043 session 2):
/// - [seek] (also a skip or a picked item: the handler seeks to an index),
///   [setSources], [stop] and turning crossfade off end it at once: the
///   outgoing song goes down to silence over [cutRamp] (no click) and
///   pauses, the incoming one comes up to its full level over the same
///   time, and the command applies to the incoming player.
/// - [pause] pauses both players and holds the fade where it is; [play]
///   plays both and goes on from there.
/// - A queue edit that removes or moves the incoming item cancels the fade
///   ([canRevertFade]): the outgoing player becomes the active one again and
///   comes back up to its own level over [cutRamp], the incoming one goes
///   down to silence and pauses, and the item that now follows is
///   preloaded (with a fresh fade when there is time for one). Any other
///   edit leaves the fade alone and reaches both players (one that removes
///   the outgoing item reaches only the incoming player: the outgoing song
///   fades out as planned and its player is loaded again afterwards).
final class CrossfadeEngine implements PlaybackEngine {
  CrossfadeEngine(
    CrossfadePlayer first,
    CrossfadePlayer second, {
    Timer Function(Duration duration, void Function() callback)? timer,
    DateTime Function()? now,
  }) : _slots = [_Slot(first), _Slot(second)],
       _startTimer = timer ?? Timer.new,
       _now = now ?? DateTime.now {
    for (final slot in _slots) {
      slot.subscriptions = [
        slot.engine.snapshots.listen(
          (snapshot) => _onSnapshot(slot, snapshot),
          onError: (Object error, StackTrace stackTrace) =>
              _onError(slot, error, stackTrace),
        ),
        slot.engine.autoAdvances.listen((index) {
          if (identical(slot, _active) && !_autoAdvances.isClosed) {
            _autoAdvances.add(index);
          }
        }),
      ];
    }
    final firstEq = first.equalizer;
    final secondEq = second.equalizer;
    equalizer = firstEq == null || secondEq == null
        ? firstEq
        : _BothEqualizers(firstEq, secondEq);
    loudness = first.loudness == null && second.loudness == null
        ? null
        : _ActiveLoudness(this);
    final firstEffects = first.effects;
    final secondEffects = second.effects;
    effects = firstEffects == null || secondEffects == null
        ? firstEffects
        : _BothEffects(firstEffects, secondEffects);
  }

  /// How often the volumes move during a fade.
  static const rampStep = Duration(milliseconds: 50);

  /// How long a song cut off during a fade takes to go silent (and the one
  /// that stays to reach its full level): short, but long enough not to
  /// click.
  static const cutRamp = Duration(milliseconds: 150);

  /// How long a standby seek may take before the next standby command goes
  /// ahead anyway (just_audio may never answer a seek into a deleted file,
  /// BUG-002).
  static const standbySeekLimit = Duration(seconds: 1);

  /// A fade due within this is started at once.
  static const _startTolerance = Duration(milliseconds: 20);

  final List<_Slot> _slots;
  final Timer Function(Duration, void Function()) _startTimer;
  final DateTime Function() _now;

  /// Both players' equalizers as one: changes go to both, the bands are
  /// the first one's. Null when the first player has none; the first one's
  /// when only it has one.
  late final DeviceEqualizer? equalizer;

  /// The active player's loudness enhancer (see the class documentation);
  /// null when neither player has one.
  late final DeviceLoudness? loudness;

  /// Both players' Bass boost and Wider stereo as one (WI-058): changes go
  /// to both, what is available is the first one's. Null when the first
  /// player has none; the first one's when only it has them.
  late final DeviceEffects? effects;

  /// Whether the item at queue index `from` runs gaplessly into the one at
  /// `to` instead of fading (the handler's same-album rule, with gapless
  /// on); asked when a fade is due. Null: every item fades.
  bool Function(int from, int to)? gaplessBetween;

  int _activeSlot = 0;
  _Slot get _active => _slots[_activeSlot];
  _Slot get _standby => _slots[1 - _activeSlot];

  final _snapshots = StreamController<EngineSnapshot>.broadcast(sync: true);
  final _autoAdvances = StreamController<int>.broadcast(sync: true);

  /// The fade length, or null while crossfade is off.
  Duration? _length;

  /// The playlist both players hold, and the modes copied to the standby.
  List<Uri> _sources = const [];
  EngineRepeat _repeat = EngineRepeat.off;
  bool _shuffle = false;
  double _speed = 1;

  /// Whether the standby holds [_sources] (only while crossfade is on).
  bool _standbyLoaded = false;

  /// The standby missed a playlist change (it was still playing out, see
  /// [_onStandbyEdit]); it is loaded again once it is free.
  bool _standbyStale = false;

  /// The item the standby was sent to, and the one it reported failing.
  int? _preloaded;
  int? _preloadFailed;

  /// The last standby command; the next runs after it.
  Future<void> _standbyTail = Future<void>.value();

  /// Commands under way that change the playlist or the crossfade; no fade
  /// starts meanwhile.
  int _busy = 0;

  /// The standby became free while a command was under way; it settles
  /// ([_settleStandby]) once none is.
  bool _settlePending = false;

  Timer? _planTimer;
  Timer? _rampTimer;
  _Fade? _fade;

  /// Short volume moves under way ([cutRamp]): a player going silent after
  /// a cut, or coming up to its full level.
  final _shifts = <_Slot, _Shift>{};
  Timer? _shiftTimer;

  /// A fade is starting (the incoming player asked to play).
  bool _starting = false;

  /// Moves on whenever a fade is cut, so a fade still starting gives up.
  int _fadeToken = 0;
  bool _disposed = false;

  /// The fade length, or null while crossfade is off.
  Duration? get length => _length;

  /// Whether a fade is under way (between the hand-over and its end; also
  /// while it is paused).
  bool get fading => _fade != null;

  /// Whether a fade under way can still be cancelled, the outgoing item
  /// becoming the current one again (see the class documentation): false
  /// when no fade is under way, or the outgoing item was removed meanwhile.
  bool get canRevertFade => _fade != null && !_standbyStale;

  @override
  EngineSnapshot get snapshot => _active.engine.snapshot;

  @override
  Stream<EngineSnapshot> get snapshots => _snapshots.stream;

  @override
  Stream<int> get autoAdvances => _autoAdvances.stream;

  @override
  Duration get position => _active.engine.position;

  @override
  List<int> get playOrder => _active.engine.playOrder;

  /// Turns crossfade on with fades of [length] (kept within
  /// [Crossfade.minLength]…[Crossfade.maxLength]), or off with null or
  /// zero. Turning it on loads the queue into the standby player; turning
  /// it off ends a fade under way (as a cut) and empties the standby.
  Future<void> setLength(Duration? length) => _run(() async {
    final wasOn = _length != null;
    _length = length == null || length <= Duration.zero
        ? null
        : Crossfade.clampLength(length);
    if (_length == null) {
      _cut();
      // A standby still going silent is emptied once it is free.
      if (_standbyLoaded && !_shifts.containsKey(_standby)) {
        await _emptyStandby();
      }
      return;
    }
    if (wasOn) return;
    await _onStandbyEdit((standby) async {
      await standby.setRepeat(_repeat);
      await standby.setShuffle(_shuffle);
    });
    await _loadStandby();
  });

  /// Plans the next fade again (e.g. after [gaplessBetween]'s answer
  /// changed).
  void replan() => _planFade();

  /// A new queue: ends a fade under way (a cut, see the class
  /// documentation).
  @override
  Future<void> setSources(
    List<Uri> sources, {
    int index = 0,
    Duration position = Duration.zero,
    List<int>? playOrder,
  }) => _run(() async {
    _cut();
    _sources = List.unmodifiable(sources);
    await _active.engine.setSources(
      sources,
      index: index,
      position: position,
      playOrder: playOrder,
    );
    if (_length != null) await _loadStandby();
  });

  /// Leaves a fade under way alone.
  @override
  Future<void> insertSources(
    int index,
    List<Uri> sources, {
    List<int>? playOrder,
  }) => _run(() async {
    _holdPlan();
    await _active.engine.insertSources(index, sources, playOrder: playOrder);
    _sources = List.unmodifiable([..._sources]..insertAll(index, sources));
    if (!_standbyLoaded) return;
    final order = _standbyOrder;
    final count = sources.length;
    await _onStandbyEdit((standby) {
      _remapOutgoing(standby, (i) => i >= index ? i + count : i);
      return standby.insertSources(index, sources, playOrder: order);
    });
    _preloaded = null; // Its indices moved; sent again.
    await _preload();
  });

  /// During a fade: removing the incoming item cancels it (see the class
  /// documentation); removing the outgoing one lets it fade out as planned.
  @override
  Future<void> removeSources(int start, int end, {List<int>? playOrder}) =>
      _run(() async {
        _holdPlan();
        bool inRange(int? i) => i != null && i >= start && i < end;
        final current = _active.engine.snapshot.index;
        final fade = _fade;
        if (fade != null && end > start) {
          if (inRange(fade.outgoingIndex)) {
            // The outgoing player keeps playing its song out; it is loaded
            // again after the fade.
            _standbyStale = true;
          } else if (inRange(current) && canRevertFade) {
            _revertFade();
          }
        } else if (_standbyLoaded && end > start && !_standbyStale) {
          // The standby may wait on an item in the range: it moves to the
          // active item (never in the range) first.
          final waiting = _standby.engine.snapshot.index;
          if (inRange(waiting) && !_shifts.containsKey(_standby)) {
            _preloaded = null;
            if (current != null) {
              await _onStandby(
                (standby) =>
                    _bounded(standby.seek(Duration.zero, index: current)),
              );
            }
          }
        }
        await _active.engine.removeSources(start, end, playOrder: playOrder);
        if (end > start) {
          _sources = List.unmodifiable([..._sources]..removeRange(start, end));
        }
        if (!_standbyLoaded) return;
        final order = _standbyOrder;
        final count = end - start;
        await _onStandbyEdit((standby) {
          _remapOutgoing(standby, (i) => i >= end ? i - count : i);
          return standby.removeSources(start, end, playOrder: order);
        });
        _preloaded = null; // Its indices moved; sent again.
        await _preload();
      });

  /// During a fade: moving the incoming item cancels it (see the class
  /// documentation); any other move leaves it alone.
  @override
  Future<void> moveSource(int from, int to, {List<int>? playOrder}) =>
      _run(() async {
        _holdPlan();
        if (_fade != null &&
            from != to &&
            from == _active.engine.snapshot.index &&
            canRevertFade) {
          _revertFade();
        }
        await _active.engine.moveSource(from, to, playOrder: playOrder);
        final moved = [..._sources];
        moved.insert(to, moved.removeAt(from));
        _sources = List.unmodifiable(moved);
        if (!_standbyLoaded) return;
        final order = _standbyOrder;
        await _onStandbyEdit((standby) {
          _remapOutgoing(standby, (i) {
            if (i == from) return to;
            if (from < to && i > from && i <= to) return i - 1;
            if (to < from && i >= to && i < from) return i + 1;
            return i;
          });
          return standby.moveSource(from, to, playOrder: order);
        });
        _preloaded = null;
        await _preload();
      });

  /// Leaves a fade under way alone.
  @override
  Future<void> setPlayOrder(List<int> order) => _run(() async {
    _holdPlan();
    await _active.engine.setPlayOrder(order);
    if (!_standbyLoaded) return;
    final copied = _standbyOrder;
    if (copied != null) {
      await _onStandbyEdit((standby) => standby.setPlayOrder(copied));
    }
    await _preload();
  });

  /// Plays; a paused fade goes on where it stopped, on both players.
  @override
  Future<void> play() async {
    final fade = _fade;
    if (fade == null || !fade.paused) return _active.engine.play();
    fade.resume(_now());
    await fade.outgoing.engine.play();
    await _active.engine.play();
    if (identical(_fade, fade) && !fade.paused && _rampTimer == null) {
      _rampTimer = _startTimer(rampStep, _step);
    }
  }

  /// Pauses; during a fade both players pause and the fade holds where it
  /// is until [play].
  @override
  Future<void> pause() async {
    _holdPlan();
    _settleShifts();
    final fade = _fade;
    if (fade != null && !fade.paused) {
      fade.pause(_now());
      _stopRamp();
      _setFadeLevels(fade, fade.progress(_now()));
      await fade.outgoing.engine.pause();
    }
    await _active.engine.pause();
  }

  /// Ends a fade under way (a cut); not counted as busy: a seek may never
  /// complete (BUG-002, see [PlaybackEngine.seek]); the standby follows the
  /// active item through its states.
  @override
  Future<void> seek(Duration position, {int? index}) async {
    _cut();
    await _active.engine.seek(position, index: index);
  }

  @override
  Future<void> setRepeat(EngineRepeat mode) => _run(() async {
    _repeat = mode;
    await _active.engine.setRepeat(mode);
    if (!_standbyLoaded) return;
    await _onStandbyEdit((standby) => standby.setRepeat(mode));
    await _preload();
  });

  /// Leaves a fade under way alone (the incoming item stays the current
  /// one).
  @override
  Future<void> setShuffle(bool enabled) => _run(() async {
    _holdPlan();
    _shuffle = enabled;
    await _active.engine.setShuffle(enabled);
    if (!_standbyLoaded) return;
    final order = _standbyOrder;
    await _onStandbyEdit((standby) async {
      await standby.setShuffle(enabled);
      if (order != null) await standby.setPlayOrder(order);
    });
    _preloaded = null;
    await _preload();
  });

  /// The active player's level (the handler's sleep fade × duck × gain);
  /// during a fade it is scaled by [Crossfade.fadeIn].
  @override
  Future<void> setVolume(double volume) async {
    final active = _active..volume = volume;
    // Coming up to its level after a cut: the next step reaches for it.
    if (_shifts[active]?.release == false) return;
    final fade = _fade;
    await _send(
      active,
      fade == null ? volume : volume * Crossfade.fadeIn(fade.progress(_now())),
    );
  }

  /// Both players, so the incoming song plays at the same speed.
  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _active.engine.setSpeed(speed);
    await _onStandby((standby) => standby.setSpeed(speed));
    _planFade();
  }

  /// Stops the active player (a fade under way ends as a cut). The standby
  /// stays paused where it waits (a stopped just_audio player loads again
  /// only to play, so it could not be preloaded); [dispose] releases it.
  @override
  Future<void> stop() async {
    _cut();
    await _active.engine.stop();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _planTimer?.cancel();
    _rampTimer?.cancel();
    _shiftTimer?.cancel();
    _shifts.clear();
    _fade = null;
    for (final slot in _slots) {
      for (final subscription in slot.subscriptions) {
        await subscription.cancel();
      }
    }
    await _snapshots.close();
    await _autoAdvances.close();
    for (final slot in _slots) {
      await slot.engine.dispose();
    }
  }

  /// The play order to give the standby with a change: the active one's
  /// while shuffle is on (else the standby would shuffle on its own).
  List<int>? get _standbyOrder =>
      _shuffle ? List.of(_active.engine.playOrder) : null;

  /// The item that plays after the active one, or null when none does or
  /// no fade leads into it (repeat one).
  int? get _next {
    final current = _active.engine.snapshot.index;
    if (current == null || _repeat == EngineRepeat.one) return null;
    if (current < 0 || current >= _sources.length) return null;
    return TransportRules.nextIn(
      _active.engine.playOrder,
      current,
      wrap: _repeat == EngineRepeat.all,
    );
  }

  /// Gives the standby the playlist, waiting at the next item.
  Future<void> _loadStandby() async {
    final sources = _sources;
    final at = _next ?? _active.engine.snapshot.index ?? 0;
    final order = _standbyOrder;
    _preloaded = sources.isEmpty ? null : at;
    _preloadFailed = null;
    _standbyLoaded = true;
    await _onStandbyEdit(
      (standby) => standby.setSources(
        sources,
        index: sources.isEmpty ? 0 : at,
        playOrder: order,
      ),
    );
  }

  Future<void> _emptyStandby() async {
    _standbyLoaded = false;
    _standbyStale = false;
    _preloaded = null;
    await _onStandby((standby) => standby.setSources(const []));
  }

  /// Sends the standby to the start of the next item, when it is not there
  /// already.
  Future<void> _preload() async {
    if (_length == null ||
        !_standbyLoaded ||
        _standbyStale ||
        _fade != null ||
        _starting ||
        _shifts.containsKey(_standby)) {
      return;
    }
    final target = _next;
    if (target == null || target == _preloaded) return;
    _preloaded = target;
    _preloadFailed = null;
    await _onStandby(
      (standby) => _bounded(standby.seek(Duration.zero, index: target)),
    );
    _planFade();
  }

  /// The standby is free again (a fade ended, or it went silent after a
  /// cut): it is emptied (crossfade off), loaded again (it missed a
  /// change) or sent to the next item.
  Future<void> _settleStandby() => _run(() async {
    if (_disposed) return;
    if (_length == null) {
      if (_standbyLoaded) await _emptyStandby();
      return;
    }
    if (_standbyStale) {
      _standbyStale = false;
      await _onStandby((standby) async {
        await standby.setRepeat(_repeat);
        await standby.setShuffle(_shuffle);
      });
      await _loadStandby();
      return;
    }
    await _preload();
  });

  /// Runs [command] on the standby player after the standby commands asked
  /// for before it.
  Future<void> _onStandby(Future<void> Function(PlaybackEngine) command) {
    final standby = _standby.engine;
    final result = _standbyTail.then((_) => command(standby));
    _standbyTail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// [_onStandby] for a playlist or mode change, unless the standby is
  /// still playing out a song cut off or has missed a change already: it
  /// is then marked to be loaded again once it is free ([_settleStandby]).
  Future<void> _onStandbyEdit(Future<void> Function(PlaybackEngine) command) {
    if (_standbyStale || _shifts.containsKey(_standby)) {
      _standbyStale = true;
      return Future<void>.value();
    }
    return _onStandby(command);
  }

  /// Gives the outgoing item of a fade under way its index after an edit
  /// [standby] is about to make.
  void _remapOutgoing(PlaybackEngine standby, int Function(int) newIndex) {
    final fade = _fade;
    final index = fade?.outgoingIndex;
    if (fade == null || index == null) return;
    if (!identical(fade.outgoing.engine, standby)) return;
    fade.outgoingIndex = newIndex(index);
  }

  /// [seek], or nothing after [standbySeekLimit].
  Future<void> _bounded(Future<void> seek) {
    final done = Completer<void>();
    final timer = _startTimer(standbySeekLimit, () {
      if (!done.isCompleted) done.complete();
    });
    seek.then<void>(
      (_) {
        timer.cancel();
        if (!done.isCompleted) done.complete();
      },
      onError: (Object _) {
        timer.cancel();
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// Runs a command that changes the playlist or the crossfade; the fade
  /// is planned again once none is under way.
  Future<void> _run(Future<void> Function() command) async {
    _busy++;
    try {
      await command();
    } finally {
      _busy--;
      if (_busy == 0) {
        if (_settlePending) {
          _settlePending = false;
          unawaited(_settleStandby());
        } else {
          _planFade();
        }
      }
    }
  }

  /// [_settleStandby] now, or once no command is under way (one that edits
  /// the playlist reads it as it goes).
  void _requestSettle() {
    if (_busy > 0) {
      _settlePending = true;
    } else {
      unawaited(_settleStandby());
    }
  }

  void _onSnapshot(_Slot slot, EngineSnapshot snapshot) {
    if (_disposed) return;
    if (identical(slot, _active)) {
      _snapshots.add(snapshot);
      if (_busy == 0) unawaited(_preload());
      _planFade();
      return;
    }
    final ranOn =
        snapshot.processing == EngineProcessing.completed ||
        snapshot.processing == EngineProcessing.idle;
    final fade = _fade;
    if (fade != null && identical(slot, fade.outgoing)) {
      // The outgoing song ended before the fade did (a late timer): it
      // must not play on into the item after it.
      if (snapshot.index != fade.outgoingIndex || ranOn) {
        scheduleMicrotask(_finishFade);
      }
      return;
    }
    final shift = _shifts[slot];
    if (shift != null && (snapshot.index != shift.index || ranOn)) {
      // A song going silent after a cut ended first.
      scheduleMicrotask(() => _endShift(slot));
    }
  }

  void _onError(_Slot slot, Object error, StackTrace stackTrace) {
    if (_disposed) return;
    if (identical(slot, _active)) {
      _snapshots.addError(error, stackTrace);
      return;
    }
    final fade = _fade;
    if (fade != null && identical(slot, fade.outgoing)) {
      scheduleMicrotask(_finishFade);
      return;
    }
    if (_shifts.containsKey(slot)) {
      scheduleMicrotask(() => _endShift(slot));
      return;
    }
    // The standby could not load the item it waits at: no fade into it;
    // the active player runs into it and reports it then.
    final index = error is PlaybackEngineException ? error.index : null;
    _preloadFailed = index ?? _preloaded;
    _planFade();
  }

  /// Starts the fade now or sets a timer for it, when one can lead into
  /// the next item from where the active player is.
  void _planFade() {
    _planTimer?.cancel();
    _planTimer = null;
    final length = _length;
    if (length == null ||
        _disposed ||
        _fade != null ||
        _starting ||
        _busy > 0 ||
        !_standbyLoaded ||
        _standbyStale ||
        _shifts.containsKey(_standby)) {
      return;
    }
    final now = _active.engine.snapshot;
    final duration = now.duration;
    final current = now.index;
    if (!now.playing ||
        now.processing != EngineProcessing.ready ||
        current == null ||
        duration == null) {
      return;
    }
    final next = _next;
    if (next == null || next != _preloaded || next == _preloadFailed) return;
    final waiting = _standby.engine.snapshot;
    if (waiting.index != next || waiting.processing == EngineProcessing.idle) {
      return;
    }
    if (gaplessBetween?.call(current, next) ?? false) return;
    final plan = Crossfade.plan(
      position: _positionOf(now),
      duration: duration,
      speed: _speed,
      length: length,
    );
    if (plan == null) return;
    if (plan.startIn <= _startTolerance) {
      unawaited(_startFade(plan.length));
    } else {
      _planTimer = _startTimer(plan.startIn, _planFade);
    }
  }

  /// Where the active player is now, from [snapshot].
  Duration _positionOf(EngineSnapshot snapshot) {
    if (!snapshot.playing) return snapshot.updatePosition;
    final since = _now().difference(snapshot.updateTime);
    return snapshot.updatePosition +
        Duration(microseconds: (since.inMicroseconds * _speed).round());
  }

  /// Starts the incoming player at volume 0, then hands over to it.
  Future<void> _startFade(Duration length) async {
    _starting = true;
    final token = _fadeToken;
    final outgoing = _active;
    final incoming = _standby;
    final outgoingIndex = outgoing.engine.snapshot.index;
    try {
      await _send(incoming, 0);
      await incoming.engine.play();
    } finally {
      _starting = false;
    }
    if (_disposed) return;
    if (token != _fadeToken || !identical(_active, outgoing)) {
      // Cut while starting: the incoming player goes back to waiting.
      await incoming.engine.pause();
      _preloaded = null;
      _planFade();
      return;
    }
    _activeSlot = _slots.indexOf(incoming);
    incoming.volume = outgoing.volume;
    _fade = _Fade(
      outgoing: outgoing,
      outgoingIndex: outgoingIndex,
      start: _now(),
      length: length,
    );
    _preloaded = null;
    _preloadFailed = null;
    (loudness as _ActiveLoudness?)?._handOver(incoming);
    _snapshots.add(incoming.engine.snapshot);
    _rampTimer = _startTimer(rampStep, _step);
  }

  /// One step of the ramps.
  void _step() {
    _rampTimer = null;
    final fade = _fade;
    if (fade == null || fade.paused || _disposed) return;
    final t = fade.progress(_now());
    _setFadeLevels(fade, t);
    if (t >= 1) {
      _finishFade();
    } else {
      _rampTimer = _startTimer(rampStep, _step);
    }
  }

  /// Both players' levels [t] of the way through [fade].
  void _setFadeLevels(_Fade fade, double t) {
    final outgoing = fade.outgoing;
    final incoming = _active;
    unawaited(_send(outgoing, outgoing.volume * Crossfade.fadeOut(t)));
    unawaited(_send(incoming, incoming.volume * Crossfade.fadeIn(t)));
  }

  void _stopRamp() {
    _rampTimer?.cancel();
    _rampTimer = null;
  }

  /// The fade is over: the outgoing player pauses (it becomes the standby)
  /// and the incoming one plays at its full level.
  void _finishFade() {
    final fade = _fade;
    if (fade == null || _disposed) return;
    _stopRamp();
    _fade = null;
    unawaited(_send(fade.outgoing, 0));
    unawaited(fade.outgoing.engine.pause());
    unawaited(_send(_active, _active.volume));
    _requestSettle();
  }

  /// No fade is planned or starts until the command under way is done.
  void _holdPlan() {
    _fadeToken++;
    _planTimer?.cancel();
    _planTimer = null;
  }

  /// Ends a fade under way at once (or stops one starting): the outgoing
  /// song goes silent over [cutRamp] and pauses, the incoming one comes up
  /// to its level over the same time.
  void _cut() {
    _holdPlan();
    final fade = _fade;
    if (fade == null) return;
    _stopRamp();
    _fade = null;
    _preloaded = null;
    _shift(fade.outgoing, release: true, index: fade.outgoingIndex);
    _shift(_active, release: false);
  }

  /// Cancels the fade under way: the outgoing player is the active one
  /// again and comes back up to its level; the incoming one goes silent
  /// and pauses, and is loaded again afterwards (the edit that cancelled
  /// the fade does not reach it).
  void _revertFade() {
    final fade = _fade;
    if (fade == null) return;
    _stopRamp();
    _fade = null;
    final incoming = _active;
    final outgoing = fade.outgoing;
    _activeSlot = _slots.indexOf(outgoing);
    _preloaded = null;
    _preloadFailed = null;
    _standbyStale = true;
    _shift(incoming, release: true, index: incoming.engine.snapshot.index);
    _shift(outgoing, release: false);
    if (fade.paused) _settleShifts();
    _snapshots.add(outgoing.engine.snapshot);
  }

  /// Starts moving [slot]'s level over [cutRamp]: to silence ([release],
  /// then it pauses), or up to its full level.
  void _shift(_Slot slot, {required bool release, int? index}) {
    _shifts[slot] = _Shift(
      from: slot.level,
      start: _now(),
      release: release,
      index: index,
    );
    _shiftTimer ??= _startTimer(rampStep, _shiftStep);
  }

  void _shiftStep() {
    _shiftTimer = null;
    if (_disposed) return;
    final now = _now();
    for (final MapEntry(key: slot, value: shift) in [..._shifts.entries]) {
      final t = shift.progress(now);
      if (t >= 1) {
        _endShift(slot);
      } else if (shift.release) {
        unawaited(_send(slot, shift.from * Crossfade.fadeOut(t)));
      } else {
        final level =
            shift.from + (slot.volume - shift.from) * Crossfade.fadeIn(t);
        unawaited(_send(slot, level));
      }
    }
    if (_shifts.isNotEmpty) _shiftTimer = _startTimer(rampStep, _shiftStep);
  }

  /// Ends [slot]'s move: silent and paused (then the standby settles), or
  /// at its full level.
  void _endShift(_Slot slot) {
    final shift = _shifts.remove(slot);
    if (shift == null || _disposed) return;
    if (_shifts.isEmpty) {
      _shiftTimer?.cancel();
      _shiftTimer = null;
    }
    if (!shift.release) {
      unawaited(_send(slot, slot.volume));
      return;
    }
    unawaited(_send(slot, 0));
    unawaited(slot.engine.pause());
    if (identical(slot, _standby)) _requestSettle();
  }

  /// Ends every move under way at once (playback pauses).
  void _settleShifts() {
    for (final slot in [..._shifts.keys]) {
      _endShift(slot);
    }
  }

  Future<void> _send(_Slot slot, double level) {
    slot.level = level;
    return slot.engine.setVolume(level);
  }
}

/// One of the two players and the level the handler last asked of it.
final class _Slot {
  _Slot(CrossfadePlayer player)
    : engine = player.engine,
      equalizer = player.equalizer,
      loudness = player.loudness;

  final PlaybackEngine engine;
  final DeviceEqualizer? equalizer;
  final DeviceLoudness? loudness;

  /// The level asked for by the handler while this player was active,
  /// before any fade.
  double volume = 1;

  /// The level last sent to the player.
  double level = 1;

  List<StreamSubscription<Object?>> subscriptions = const [];
}

/// A fade under way.
final class _Fade {
  _Fade({
    required this.outgoing,
    required this.outgoingIndex,
    required DateTime start,
    required this.length,
  }) : _since = start;

  final _Slot outgoing;

  /// The outgoing item's index in the outgoing player (it moves with the
  /// edits that player gets).
  int? outgoingIndex;
  final Duration length;

  /// Time faded before the last pause, and since when it runs (null while
  /// paused).
  Duration _done = Duration.zero;
  DateTime? _since;

  bool get paused => _since == null;

  void pause(DateTime now) {
    final since = _since;
    if (since == null) return;
    _done += now.difference(since);
    _since = null;
  }

  void resume(DateTime now) => _since ??= now;

  /// How far through the fade [now] is, 0…1.
  double progress(DateTime now) {
    if (length <= Duration.zero) return 1;
    final since = _since;
    final done =
        _done + (since == null ? Duration.zero : now.difference(since));
    final t = done.inMicroseconds / length.inMicroseconds;
    return t.clamp(0, 1).toDouble();
  }
}

/// A player's level moving over [CrossfadeEngine.cutRamp], from [from]:
/// to silence ([release]; [index] is the item it plays out) or up to its
/// full level.
final class _Shift {
  _Shift({
    required this.from,
    required this.start,
    required this.release,
    this.index,
  });

  final double from;
  final DateTime start;
  final bool release;
  final int? index;

  double progress(DateTime now) {
    final t =
        now.difference(start).inMicroseconds /
        CrossfadeEngine.cutRamp.inMicroseconds;
    return t.clamp(0, 1).toDouble();
  }
}

/// Both players' equalizers as one [DeviceEqualizer]: the first is the one
/// the handler waits for; the second follows with the latest settings, one
/// change at a time (Android gives a player's equalizer its bands only once
/// that player has loaded audio, so the second may wait until crossfade
/// first loads it; the handler is never held up by it).
final class _BothEqualizers implements DeviceEqualizer {
  _BothEqualizers(this._first, this._second);

  final DeviceEqualizer _first;
  final DeviceEqualizer _second;

  List<double>? _gains;
  bool? _enabled;
  List<double>? _sentGains;
  bool? _sentEnabled;
  bool _sending = false;

  @override
  Future<DeviceEqualizerInfo> get info => _first.info;

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    unawaited(_sendToSecond());
    await _first.setEnabled(enabled);
  }

  @override
  Future<void> setGains(List<double> gainsDb) async {
    _gains = List.unmodifiable(gainsDb);
    unawaited(_sendToSecond());
    await _first.setGains(gainsDb);
  }

  Future<void> _sendToSecond() async {
    if (_sending) return;
    _sending = true;
    try {
      while (true) {
        final gains = _gains;
        final enabled = _enabled;
        if (gains != null && !identical(gains, _sentGains)) {
          await _second.setGains(gains);
          _sentGains = gains;
        } else if (enabled != null && enabled != _sentEnabled) {
          await _second.setEnabled(enabled);
          _sentEnabled = enabled;
        } else {
          break;
        }
      }
    } on Object {
      // Refused: the next change sends everything again.
      _sentGains = null;
      _sentEnabled = null;
    } finally {
      _sending = false;
    }
  }
}

/// The active player's loudness enhancer as one [DeviceLoudness]: a boost
/// goes to the player that plays the current item; at a hand-over the
/// incoming player gets the boost last asked for (the outgoing song keeps
/// its own through the fade).
final class _ActiveLoudness implements DeviceLoudness {
  _ActiveLoudness(this._engine);

  final CrossfadeEngine _engine;
  double? _wanted;

  @override
  Future<void> setBoost(double db) async {
    _wanted = db;
    await _engine._active.loudness?.setBoost(db);
  }

  void _handOver(_Slot incoming) {
    final wanted = _wanted;
    final loudness = incoming.loudness;
    if (wanted == null || loudness == null) return;
    unawaited(loudness.setBoost(wanted).catchError((Object _) {}));
  }
}

/// Both players' effects as one [DeviceEffects] (WI-058): a change goes to
/// both players at once, so the fade's incoming song already plays with
/// them; the phone's available effects are the first player's (the same
/// phone answers for both).
final class _BothEffects implements DeviceEffects {
  _BothEffects(this._first, this._second);

  final DeviceEffects _first;
  final DeviceEffects _second;

  @override
  Future<Set<SoundEffect>> get available => _first.available;

  @override
  Future<void> apply(Set<SoundEffect> on) async {
    await Future.wait([_first.apply(on), _second.apply(on)]);
  }
}
