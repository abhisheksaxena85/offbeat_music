import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../tokens/radii.dart';
import 'artwork.dart';
import '../../theme/sleeve_shape.dart';

/// The tag of the sleeve that grows from the dock into Now Playing
/// (`design-direction.md` §6, move 2; WI-028). The docks' sleeves carry it
/// (Simple's `OffbeatDisc`, Studio's square sleeve); [OffbeatSleeveHero]
/// lands it. Moved here from `lib/app/placeholder_pages.dart` in WI-036, so
/// Now Playing (`features/player`) can land it without importing the app.
const Object nowPlayingSleeveTag = 'now-playing-sleeve';

/// Now Playing's large sleeve as the landing place of the dock's sleeve
/// (a [Hero] on [nowPlayingSleeveTag]; WI-028, WI-029, WI-036).
///
/// In flight the dock's sleeve squares off to the large sleeve's 10 px
/// corners as it grows (the flight's rect does the growing): from round
/// (Simple's turning disc) or from the dock sleeve's own corners (Studio's
/// square sleeve, read from the dock-side Hero's [OffbeatArtwork]). With
/// reduce motion there is no flight (the page only fades, §6).
class OffbeatSleeveHero extends StatelessWidget {
  const OffbeatSleeveHero({
    super.key,
    required this.image,
    required this.size,
    this.semanticLabel,
    this.tag = nowPlayingSleeveTag,
  });

  final ImageProvider? image;

  /// Edge of the large sleeve.
  final double size;

  /// What the sleeve shows, read out (e.g. "Album cover: …").
  final String? semanticLabel;

  final Object tag;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return HeroMode(
      enabled: !reduceMotion,
      child: Hero(
        tag: tag,
        flightShuttleBuilder: (flight, animation, direction, from, to) =>
            _SleeveInFlight(
              animation: animation,
              artwork: image,
              thumbnailSize: size,
              dockRadius: _SleeveInFlight.dockRadiusOf(
                direction == HeroFlightDirection.push ? from : to,
              ),
            ),
        child: OffbeatArtwork(
          image: image,
          size: size,
          semanticLabel: semanticLabel,
        ),
      ),
    );
  }
}

/// The sleeve between the dock and Now Playing: the dock's sleeve squaring
/// off to the large sleeve's 10 px corners as it grows. Shows the large
/// sleeve's thumbnail, already decoded by the time the flight starts.
class _SleeveInFlight extends StatelessWidget {
  const _SleeveInFlight({
    required this.animation,
    required this.artwork,
    required this.thumbnailSize,
    required this.dockRadius,
  });

  /// The corner radius of the dock's sleeve, the Hero in [dockHero]: a
  /// square [OffbeatArtwork] sleeve keeps its corners
  /// ([OffbeatRadii.sleeveFor]); anything else (the disc's turning round
  /// sleeve) is round (null).
  static double? dockRadiusOf(BuildContext dockHero) {
    final widget = dockHero.widget;
    final child = widget is Hero ? widget.child : null;
    return child is OffbeatArtwork && child.shape == OffbeatArtworkShape.sleeve
        ? OffbeatSleeveShape.radiusOf(dockHero, child.size)
        : null;
  }

  /// 0 at the dock, 1 at Now Playing (in both directions).
  final Animation<double> animation;
  final ImageProvider? artwork;
  final double thumbnailSize;

  /// The dock sleeve's corner radius; null for round.
  final double? dockRadius;

  @override
  Widget build(BuildContext context) {
    final artwork = this.artwork;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          return ClipRRect(
            borderRadius: BorderRadius.circular(
              lerpDouble(
                dockRadius ?? side / 2,
                OffbeatRadii.sleeveLarge * OffbeatSleeveShape.scaleOf(context),
                animation.value,
              )!,
            ),
            child: child,
          );
        },
      ),
      child: artwork == null
          ? FittedBox(child: OffbeatArtwork(image: null, size: thumbnailSize))
          : Image(
              image: OffbeatArtwork.thumbnailOf(
                artwork,
                size: thumbnailSize,
                devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
              ),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            ),
    );
  }
}
