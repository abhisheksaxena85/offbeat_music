import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, setEquals;
import 'package:flutter/services.dart';

import '../domain/sound_effects.dart';

/// [DeviceEffects] of one player through the app's Kotlin plugin
/// (`EffectsPlugin`, channel `offbeat/effects`), WI-058, ADR-011.
///
/// Android makes effects per audio session, and a just_audio player gets
/// its session when it first loads audio (and a new one if it is rebuilt),
/// so this follows the player's [sessionIds]: the effects asked for go to
/// each new session, and a session that is replaced is released. Calls
/// reach the plugin one at a time, and only what changed is sent.
///
/// Protocol:
/// - `available()` → `{bassBoost: bool, widerStereo: bool}`: whether the
///   phone lists the effect and, made on a fresh session, it takes a
///   strength.
/// - `apply({session: int > 0, bassBoost: int, widerStereo: int})`: each
///   strength 0–1000; above 0 makes the effect on the session (once), sets
///   it and turns it on, 0 turns it off and releases it. Answers `state`.
/// - `release({session: int})`: releases the session's effects.
/// - `state({session: int})` → `{bassBoost: {enabled, hasControl,
///   strength} | null, widerStereo: … | null}` (null: not made), the debug
///   readback.
/// - Errors: `badArguments`.
final class ChannelDeviceEffects implements DeviceEffects {
  ChannelDeviceEffects(Stream<int?> sessionIds, {MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName) {
    _subscription = sessionIds.listen((id) {
      _session = id == null || id <= 0 ? null : id;
      unawaited(
        _sync().catchError((Object error) {
          debugPrint('Effects not applied to session $_session: $error');
        }),
      );
    });
  }

  static const channelName = 'offbeat/effects';

  final MethodChannel _channel;
  late final StreamSubscription<int?> _subscription;

  /// The player's audio session now; null until it has one.
  int? _session;

  /// The effects asked for last.
  Set<SoundEffect> _wanted = const {};

  /// The session the plugin holds effects for, and what it has there (null
  /// while unknown, e.g. after a failed call).
  int? _sentSession;
  Set<SoundEffect>? _sent;

  /// The last call to the plugin; the next runs after it.
  Future<void> _tail = Future<void>.value();

  Future<Set<SoundEffect>>? _available;

  @override
  Future<Set<SoundEffect>> get available {
    final known = _available;
    if (known != null) return known;
    final reading = _available = _readAvailable();
    reading
        .then<void>(
          (_) {},
          onError: (Object _) {
            // Ask again next time.
            if (identical(_available, reading)) _available = null;
          },
        )
        .ignore();
    return reading;
  }

  Future<Set<SoundEffect>> _readAvailable() async {
    final found = await _channel.invokeMapMethod<String, Object?>('available');
    return {
      for (final effect in SoundEffect.values)
        if (found?[effect.name] == true) effect,
    };
  }

  @override
  Future<void> apply(Set<SoundEffect> on) {
    _wanted = Set.unmodifiable(on);
    return _sync();
  }

  /// Brings the plugin to [_wanted] on [_session], after the calls before.
  Future<void> _sync() {
    final step = _tail.then((_) async {
      final session = _session;
      final sentSession = _sentSession;
      if (sentSession != null && sentSession != session) {
        _sentSession = null;
        _sent = null;
        await _channel.invokeMethod<void>('release', {'session': sentSession});
      }
      if (session == null) return;
      final wanted = _wanted;
      final sent = _sent;
      if (_sentSession == session && sent != null && setEquals(sent, wanted)) {
        return;
      }
      // Nothing to turn off on a session that has never had effects.
      if (_sentSession != session && wanted.isEmpty) {
        _sentSession = session;
        _sent = const {};
        return;
      }
      _sentSession = session;
      _sent = null; // unknown until the plugin answers
      await _channel.invokeMethod<Object?>('apply', {
        'session': session,
        for (final effect in SoundEffect.values)
          effect.name: wanted.contains(effect) ? effect.strength : 0,
      });
      _sent = wanted;
    });
    _tail = step.catchError((Object _) {});
    return step;
  }

  /// What the plugin has on the player's session now (debug readback,
  /// WI-058 AC2); null before the player has a session.
  Future<Map<String, Object?>?> state() async {
    final session = _session;
    if (session == null) return null;
    return _channel.invokeMapMethod<String, Object?>('state', {
      'session': session,
    });
  }

  /// Stops following the player and releases its session's effects.
  Future<void> dispose() async {
    await _subscription.cancel();
    _session = null;
    await _sync();
  }
}
