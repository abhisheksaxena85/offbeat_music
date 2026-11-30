import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import '../../tokens/elevation.dart';
import '../../tokens/radii.dart';
import '../../tokens/spacing.dart';
import 'frosted_surface.dart';

/// Sheet scaffold (`kit.js` `K.sheet`): `surface-2` with 28 px top
/// corners, a 36 × 4 handle, an optional [header], and the content under
/// it. In the light theme it carries the floating shadow (§4).
///
/// The handle and [header] stay pinned while the content scrolls; they are
/// translucent with a background blur, so the content shows through as it
/// passes under them, and solid when transparency is reduced
/// (`OffbeatFrostedSurface`).
///
/// The sheet is as tall as its content, up to the height it is given.
/// Present it with a scrim (`OffbeatColors.scrim`); the modal route belongs
/// to the screens that open sheets.
class OffbeatSheet extends StatelessWidget {
  /// A sheet whose content is one box widget.
  OffbeatSheet({
    super.key,
    required Widget child,
    this.header,
    this.semanticLabel,
    this.bottomPadding,
    this.handleGap = defaultHandleGap,
  }) : slivers = [SliverToBoxAdapter(child: child)];

  /// A sheet whose content is a list of slivers (long, lazy lists).
  const OffbeatSheet.slivers({
    super.key,
    required this.slivers,
    this.header,
    this.semanticLabel,
    this.bottomPadding,
    this.handleGap = defaultHandleGap,
  });

  final List<Widget> slivers;

  /// Pinned under the handle (a title row, the track being acted on).
  final Widget? header;

  /// Names the sheet for screen readers ("Track options").
  final String? semanticLabel;

  /// Space under the content; by default the system's bottom inset (home
  /// indicator, gesture bar), at least [minBottomPadding].
  final double? bottomPadding;

  /// Space between the handle and what follows (`kit.js`: 8 by default).
  final double handleGap;

  static const Size handleSize = Size(36, 4);
  static const double handleTop = 10;
  static const double defaultHandleGap = 8;
  static const double minBottomPadding = OffbeatSpacing.s16;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    const radius = BorderRadius.vertical(
      top: Radius.circular(OffbeatRadii.sheet),
    );
    final bottom =
        bottomPadding ??
        math.max(MediaQuery.viewPaddingOf(context).bottom, minBottomPadding);
    return Semantics(
      scopesRoute: true,
      namesRoute: semanticLabel != null,
      explicitChildNodes: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: c.surface2,
          shape: const RoundedRectangleBorder(borderRadius: radius),
          shadows: OffbeatElevation.floatingShadow(theme.brightness),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: CustomScrollView(
            shrinkWrap: true,
            slivers: [
              PinnedHeaderSliver(
                child: OffbeatFrostedSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          top: handleTop,
                          bottom: handleGap,
                        ),
                        child: Center(
                          child: ExcludeSemantics(
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: c.surface3,
                                shape: const StadiumBorder(),
                              ),
                              child: SizedBox.fromSize(size: handleSize),
                            ),
                          ),
                        ),
                      ),
                      ?header,
                    ],
                  ),
                ),
              ),
              ...slivers,
              SliverToBoxAdapter(child: SizedBox(height: bottom)),
            ],
          ),
        ),
      ),
    );
  }
}
