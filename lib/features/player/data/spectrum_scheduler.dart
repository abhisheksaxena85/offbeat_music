import 'dart:async';

import '../../library/domain/media_id.dart';
import '../domain/spectrum.dart';
import 'spectrum_cache.dart';

/// Where a track's file is and when it last changed, for [SpectrumScheduler].
typedef SpectrumTrack = ({Uri uri, DateTime modified});

/// Makes the spectra the visualizer needs (WI-059), one at a time, in the
/// order [want] gives them (the playing song, then the next one), each once
/// per version of its file (kept in [SpectrumCache]). A song no longer
/// wanted (skipped) is cancelled if it is being made. The decoding runs in
/// the Kotlin plugin's worker, never on the UI isolate.
final class SpectrumScheduler {
  SpectrumScheduler({
    required this._source,
    required this._cache,
    required this._track,
  });

  final SpectrumSource _source;
  final Future<SpectrumCache> _cache;
  final Future<SpectrumTrack?> Function(MediaId id) _track;

  List<MediaId> _wanted = const [];
  final Set<MediaId> _failed = {};
  final Map<MediaId, List<Completer<bool>>> _waiters = {};
  MediaId? _making;
  bool _pumping = false;

  /// Something changed since the pump last looked (a new [want], a waiter).
  bool _dirty = false;
  bool _disposed = false;

  /// The songs wanted, first first; an empty list stops everything.
  void want(List<MediaId> ids) {
    if (_disposed) return;
    final wanted = <MediaId>[];
    for (final id in ids) {
      if (!wanted.contains(id)) wanted.add(id);
    }
    for (final id in _wanted) {
      if (!wanted.contains(id)) {
        _failed.remove(id);
        _settle(id, false);
      }
    }
    _wanted = List.unmodifiable(wanted);
    final making = _making;
    if (making != null && !wanted.contains(making)) {
      unawaited(_source.cancel().catchError((Object _) {}));
    }
    unawaited(_pump());
  }

  /// [id]'s spectrum: from the cache, else once made if it is wanted. Null
  /// when it is not wanted (and not cached), cannot be made, or stops being
  /// wanted first.
  Future<Spectrum?> spectrumOf(MediaId id) async {
    final waiter = _wanted.contains(id) ? Completer<bool>() : null;
    if (waiter != null) {
      (_waiters[id] ??= []).add(waiter);
      unawaited(_pump());
    }
    final cached = await _read(id);
    if (cached != null || waiter == null || !await waiter.future) {
      _waiters[id]?.remove(waiter);
      return cached;
    }
    return _read(id);
  }

  /// Stops: cancels what is being made and answers every waiter with null.
  void dispose() {
    want(const []);
    _disposed = true;
  }

  Future<Spectrum?> _read(MediaId id) async {
    final track = await _track(id);
    if (track == null) return null;
    try {
      return await (await _cache).read(id.value, track.modified);
    } on Object {
      return null;
    }
  }

  void _settle(MediaId id, bool made) {
    final waiters = _waiters.remove(id);
    if (waiters == null) return;
    for (final waiter in waiters) {
      if (!waiter.isCompleted) waiter.complete(made);
    }
  }

  /// Makes the first wanted spectrum that is not cached, then the next…
  Future<void> _pump() async {
    _dirty = true;
    if (_pumping) return;
    _pumping = true;
    try {
      while (!_disposed) {
        _dirty = false;
        MediaId? next;
        SpectrumTrack? nextTrack;
        for (final id in _wanted) {
          if (_failed.contains(id)) continue;
          final track = await _track(id);
          if (track == null) {
            _failed.add(id);
            _settle(id, false);
            continue;
          }
          if (await _read(id) != null) {
            _settle(id, true);
            continue;
          }
          next = id;
          nextTrack = track;
          break;
        }
        if (next == null || nextTrack == null) {
          if (_dirty) continue;
          return;
        }
        // Skipped while its file was looked up.
        if (!_wanted.contains(next)) continue;
        _making = next;
        try {
          final cache = await _cache;
          final path = await cache.prepare(next.value, nextTrack.modified);
          if (!_wanted.contains(next)) continue;
          await _source.make(nextTrack.uri, path);
          _settle(next, true);
        } on SpectrumCancelled {
          // Skipped: the loop goes on with what is wanted now.
        } on Object {
          if (_wanted.contains(next)) {
            _failed.add(next);
            _settle(next, false);
          }
        } finally {
          _making = null;
        }
      }
    } finally {
      _pumping = false;
    }
  }
}
