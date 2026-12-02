import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MissingPluginException;

import '../domain/widget_snapshot.dart';
import 'widget_store.dart';
import 'widget_thumbnails.dart';

/// Writes what the home-screen widgets show (WI-050) and has them redraw.
///
/// [show] takes the latest [WidgetSnapshot]; writes run one at a time, and
/// snapshots that arrive while one is written collapse into the newest, so
/// the widgets never go back to an older state. Only values that changed
/// are written; a snapshot that changes nothing redraws nothing.
///
/// Artwork goes as square PNG thumbnails ([WidgetThumbnails]); thumbnails
/// the widgets no longer show are deleted after each write.
///
/// A failed write is logged and the next snapshot writes everything again.
/// Where the widget plugin is missing (tests, a platform without widgets)
/// the bridge stops quietly.
class HomeWidgetBridge {
  HomeWidgetBridge({
    required this._store,
    required this._thumbnails,
    required this.processId,
  });

  final HomeWidgetStore _store;
  final WidgetThumbnails _thumbnails;

  /// This process's id ([WidgetKeys.processId]).
  final int processId;

  WidgetSnapshot? _next;
  Future<void> _writes = Future.value();
  Map<String, Object> _written = const {};
  bool _unavailable = false;

  /// What was last written, by key (for tests).
  @visibleForTesting
  Map<String, Object> get written => Map.unmodifiable(_written);

  /// Shows [snapshot] on the widgets. Completes when it (or a newer one) is
  /// written.
  Future<void> show(WidgetSnapshot snapshot) {
    _next = snapshot;
    return _writes = _writes.then((_) => _writeNext());
  }

  Future<void> _writeNext() async {
    final snapshot = _next;
    if (snapshot == null || _unavailable) return;
    _next = null;
    try {
      final values = await _valuesOf(snapshot);
      final changed = {
        for (final MapEntry(:key, :value) in values.entries)
          if (_written[key] != value) key: value,
      };
      if (changed.isEmpty) return;
      _written = const {};
      await _store.save(changed);
      await _store.redraw();
      _written = values;
      await _thumbnails.keepOnly({
        for (final MapEntry(:key, :value) in values.entries)
          if (_isArtworkKey(key) && value is String && value.isNotEmpty) value,
      });
    } on MissingPluginException {
      _unavailable = true;
    } catch (error, stack) {
      debugPrint('Offbeat widgets: not updated: $error');
      debugPrintStack(stackTrace: stack, maxFrames: 6);
    }
  }

  static bool _isArtworkKey(String key) =>
      key == WidgetKeys.artwork ||
      List.generate(
        WidgetSnapshot.maxUpNext,
        WidgetKeys.upNextArtwork,
      ).contains(key);

  Future<String> _thumbnail(Uri? artwork, int size) async {
    if (artwork == null) return '';
    return await _thumbnails.thumbnail(artwork, size) ?? '';
  }

  /// Every key the widgets read, with its value for [snapshot].
  Future<Map<String, Object>> _valuesOf(WidgetSnapshot snapshot) async {
    final track = snapshot.track;
    final progress = snapshot.progress;
    return {
      WidgetKeys.hasTrack: track != null,
      WidgetKeys.title: track?.title ?? '',
      WidgetKeys.artist: track?.artist ?? '',
      WidgetKeys.artwork: await _thumbnail(track?.artwork, WidgetSizes.artwork),
      WidgetKeys.playing: track != null && snapshot.playing,
      WidgetKeys.progress: progress == null
          ? -1
          : (progress.clamp(0.0, 1.0) * 1000).round(),
      WidgetKeys.accent: widgetColor(snapshot.accent),
      WidgetKeys.accentLight: widgetColor(snapshot.accentLight),
      WidgetKeys.onAccent: widgetColor(snapshot.onAccent),
      WidgetKeys.studio: snapshot.studio,
      WidgetKeys.upNextCount: snapshot.upNext.length,
      WidgetKeys.processId: processId,
      for (var i = 0; i < WidgetSnapshot.maxUpNext; i++) ...{
        WidgetKeys.upNextTitle(i): i < snapshot.upNext.length
            ? snapshot.upNext[i].title
            : '',
        WidgetKeys.upNextArtist(i): i < snapshot.upNext.length
            ? snapshot.upNext[i].artist
            : '',
        WidgetKeys.upNextArtwork(i): i < snapshot.upNext.length
            ? await _thumbnail(
                snapshot.upNext[i].artwork,
                WidgetSizes.upNextArtwork,
              )
            : '',
      },
    };
  }
}
