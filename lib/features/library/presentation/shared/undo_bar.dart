import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../settings/domain/settings_values.dart';
import '../simple/simple_playlist_view.dart';
import '../studio/studio_playlist_view.dart';
import 'playlist_parts.dart';

// The undo bar (WI-035): "Removed from …", "Deleted …" with Undo, above
// the dock. It lives in the app's top overlay, so it stays while the
// screen that made it goes (deleting a playlist goes back to the Library).

/// Shows and hides the one undo bar.
abstract final class UndoBar {
  /// How long "Undo" stays offered (not timed while a screen reader is
  /// on: it stays until the next bar or Undo).
  static const Duration showFor = Duration(seconds: 6);

  static OverlayEntry? _entry;

  /// The dock's height in [mode], edge included: the bar sits 12 above it.
  static double dockHeightOf(AppMode mode) => switch (mode) {
    AppMode.simple => SimplePlaylistView.look.dockHeight,
    AppMode.studio => StudioPlaylistView.look.dockHeight,
  };

  /// Shows [message] with Undo in place of any bar showing. Undo hides the
  /// bar and runs [onUndo]; when the bar goes without Undo (its time is up,
  /// or another bar takes its place), [onExpired] runs.
  ///
  /// [overlay] is the app's top overlay (`Overlay.of(context, rootOverlay:
  /// true)`, taken while the screen that asks is still there).
  static void show(
    OverlayState overlay, {
    required AppMode mode,
    required String message,
    required Future<void> Function() onUndo,
    Future<void> Function()? onExpired,
  }) {
    if (!overlay.mounted) return;
    hide();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _UndoBarEntry(
        mode: mode,
        message: message,
        onUndo: () {
          _remove(entry);
          unawaited(onUndo());
        },
        onTimeUp: () => _remove(entry),
        onExpired: onExpired,
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  /// Hides the bar showing, if any (its [show]'s `onExpired` runs).
  static void hide() {
    final entry = _entry;
    if (entry != null) _remove(entry);
  }

  static void _remove(OverlayEntry entry) {
    if (identical(_entry, entry)) _entry = null;
    if (entry.mounted) entry.remove();
    entry.dispose();
  }
}

class _UndoBarEntry extends StatefulWidget {
  const _UndoBarEntry({
    required this.mode,
    required this.message,
    required this.onUndo,
    required this.onTimeUp,
    this.onExpired,
  });

  final AppMode mode;
  final String message;
  final VoidCallback onUndo;
  final VoidCallback onTimeUp;
  final Future<void> Function()? onExpired;

  @override
  State<_UndoBarEntry> createState() => _UndoBarEntryState();
}

class _UndoBarEntryState extends State<_UndoBarEntry> {
  Timer? _timer;
  bool _undone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer ??= MediaQuery.accessibleNavigationOf(context)
        ? null
        : Timer(UndoBar.showFor, widget.onTimeUp);
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (!_undone) {
      final expired = widget.onExpired;
      if (expired != null) unawaited(expired());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: OffbeatSpacing.screenMargin,
      right: OffbeatSpacing.screenMargin,
      bottom:
          OffbeatDockGeometry.bottomOf(context) +
          UndoBar.dockHeightOf(widget.mode) +
          OffbeatSpacing.s12,
      // The top overlay has no Material above it: without one, text gets
      // Flutter's "missing Material" underline.
      child: Material(
        type: MaterialType.transparency,
        child: PlaylistUndoBar(
          message: widget.message,
          onUndo: () {
            _undone = true;
            widget.onUndo();
          },
        ),
      ),
    );
  }
}
