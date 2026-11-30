import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/motion.dart';
import '../controls/control_colors.dart';
import '../controls/pressable.dart';
import 'artwork.dart';

/// The dock's spinning sleeve (`kit.js` `K.disc`, signature element 1): the
/// playing track's artwork as a circle inside a 4 px progress ring, with an
/// 8 px `surface-2` spindle hole in the middle.
///
/// - The ring is a conic sweep from twelve o'clock: the accent for
///   [progress], `surface-3` for the rest (§2.2, "the dock's progress
///   ring").
/// - While [playing], the sleeve turns once every [spinPeriod]
///   (`design-direction.md` §6, move 1); paused, it stops where it is.
/// - With reduce motion it does not turn at all (§6).
///
/// Tapping it opens the player; read as "Open player. {title} by
/// {artist}". The target is at least 48 × 48.
class OffbeatDisc extends StatefulWidget {
  const OffbeatDisc({
    super.key,
    required this.artwork,
    required this.progress,
    required this.playing,
    required this.title,
    required this.artist,
    required this.onTap,
    this.size = defaultSize,
    this.focusNode,
  });

  final ImageProvider? artwork;

  /// Share of the track played, 0–1.
  final double progress;

  final bool playing;
  final String title;
  final String artist;
  final VoidCallback? onTap;

  /// Outer edge, ring included (`kit.js`: 48 in the dock).
  final double size;

  final FocusNode? focusNode;

  static const double defaultSize = 48;

  /// Width of the progress ring (`size - 8` for the sleeve).
  static const double ringWidth = 4;

  /// Diameter of the spindle hole.
  static const double holeSize = 8;

  /// One turn (`kit.js`: `spin 9s linear infinite`).
  static const Duration spinPeriod = Duration(seconds: 9);

  @override
  State<OffbeatDisc> createState() => _OffbeatDiscState();
}

class _OffbeatDiscState extends State<OffbeatDisc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: OffbeatDisc.spinPeriod,
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _sync();
  }

  @override
  void didUpdateWidget(OffbeatDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final turn = widget.playing && !_reduceMotion;
    if (turn && !_spin.isAnimating) {
      // Carries on from where it stopped.
      _spin.repeat();
    } else if (!turn && _spin.isAnimating) {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final inner = widget.size - OffbeatDisc.ringWidth * 2;
    final Widget sleeve = OffbeatArtwork.artist(
      image: widget.artwork,
      size: inner,
      placeholderIcon: OffbeatIcons.disc3,
    );
    return OffbeatPressable(
      onPressed: widget.onTap,
      semanticLabel: AppLocalizations.of(context)
          .discOpenPlayer(widget.title, widget.artist),
      excludeChildSemantics: true,
      isLink: true,
      focusNode: widget.focusNode,
      builder: (context, states) => Center(
        widthFactor: 1,
        heightFactor: 1,
        child: FocusRing(
          visible: states.contains(WidgetState.focused),
          child: SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(
              painter: _RingPainter(
                progress: widget.progress.clamp(0.0, 1.0),
                played: colors.accent,
                rest: t.surface3,
              ),
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // No rotation at all with reduce motion, not a paused
                    // one.
                    if (_reduceMotion)
                      sleeve
                    else
                      RotationTransition(turns: _spin, child: sleeve),
                    AnimatedOpacity(
                      duration: OffbeatMotion.micro,
                      opacity: states.contains(WidgetState.pressed) ? 1 : 0,
                      child: Container(
                        width: inner,
                        height: inner,
                        decoration: ShapeDecoration(
                          color: t.text1.withValues(
                            alpha: ControlColors.pressedOverlayOpacity,
                          ),
                          shape: const CircleBorder(),
                        ),
                      ),
                    ),
                    Container(
                      width: OffbeatDisc.holeSize,
                      height: OffbeatDisc.holeSize,
                      decoration: ShapeDecoration(
                        color: t.surface2,
                        shape: const CircleBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.played,
    required this.rest,
  });

  final double progress;
  final Color played;
  final Color rest;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawOval(rect, Paint()..color = rest);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        true,
        Paint()..color = played,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.played != played || old.rest != rest;
}
