import 'package:flutter/material.dart';

import '../../tokens/colors.dart';

/// The fade at the bottom of a screen with a dock (`kit.js` `K.fade`): `bg`
/// solid over the bottom 22 %, then fading to transparent at the top, so
/// content scrolls softly under the dock. Ignores touches and is hidden from
/// screen readers. Place it at the bottom of a `Stack`, under the dock.
class OffbeatFade extends StatelessWidget {
  const OffbeatFade({super.key, this.height = simpleHeight});

  final double height;

  /// Height in Simple mode (`kit.js`: 150, Variant A).
  static const double simpleHeight = 150;

  /// Height in Studio mode (`kit.js`: 210, Variant B).
  static const double studioHeight = 210;

  /// Share of the height that is solid `bg`, from the bottom.
  static const double solidShare = 0.22;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [c.bg, c.bg, c.bg.withValues(alpha: 0)],
                stops: const [0, solidShare, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
