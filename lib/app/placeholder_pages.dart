import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/components/music/artwork.dart';
import '../design/tokens/radii.dart';
import '../design/tokens/spacing.dart';
import '../features/player/data/playback_providers.dart';
import '../l10n/app_localizations.dart';

/// Stand-in for a screen that a later work item builds. Shows its location
/// and, when given, which screen of the inventory it stands in for.
class RoutePlaceholderPage extends StatelessWidget {
  const RoutePlaceholderPage({
    required this.location,
    this.screen,
    this.header,
    super.key,
  });

  final String location;

  /// The screen's inventory ID and name, e.g. `S-20 Album`.
  final String? screen;

  /// Shown at the top, above the location (Now Playing's sleeve, WI-028);
  /// the page then scrolls.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (screen case final screen?) ...[
            Text(screen, style: textTheme.bodyMedium),
            const SizedBox(height: 8),
          ],
          Text(
            location,
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
    final header = this.header;
    return Scaffold(
      body: header == null
          ? Center(child: text)
          : SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [header, text],
                ),
              ),
            ),
    );
  }
}

/// The tag of the sleeve that grows from the dock into Now Playing
/// (`design-direction.md` §6, move 2; WI-028). The dock's `OffbeatDisc`
/// carries it; [NowPlayingPlaceholderPage] lands it.
const Object nowPlayingSleeveTag = 'now-playing-sleeve';

/// Stand-in for S-30 Now Playing until WI-036: the placeholder with the
/// current track's large sleeve where the artboard draws it (310 px, 10 px
/// corners, 20 px from the left under the 44 px top row; narrower screens
/// keep the 20 px margins), so the dock's sleeve has somewhere to grow to.
/// Nothing playing: the placeholder alone.
class NowPlayingPlaceholderPage extends ConsumerWidget {
  const NowPlayingPlaceholderPage({
    required this.location,
    this.screen,
    super.key,
  });

  final String location;
  final String? screen;

  /// The large sleeve's size and the space above it (`A-S30-NowPlaying`).
  static const double sleeveSize = 310;
  static const double sleeveTop = 44 + OffbeatSpacing.s8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(currentTrackProvider);
    final artUri = item?.artUri;
    final artwork = artUri != null && artUri.scheme == 'file'
        ? FileImage(File.fromUri(artUri))
        : null;
    final size = math.min(
      sleeveSize,
      MediaQuery.sizeOf(context).width - OffbeatSpacing.screenMargin * 2,
    );
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return RoutePlaceholderPage(
      location: location,
      screen: screen,
      header: item == null
          ? null
          : Padding(
              padding: const EdgeInsetsDirectional.only(
                start: OffbeatSpacing.screenMargin,
                top: sleeveTop,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                // Reduce motion: no flight, the page only fades (§6).
                child: HeroMode(
                  enabled: !reduceMotion,
                  child: Hero(
                    tag: nowPlayingSleeveTag,
                    flightShuttleBuilder:
                        (flight, animation, direction, from, to) =>
                            _SleeveInFlight(
                              animation: animation,
                              artwork: artwork,
                              thumbnailSize: size,
                              dockRadius: _SleeveInFlight.dockRadiusOf(
                                direction == HeroFlightDirection.push
                                    ? from
                                    : to,
                              ),
                            ),
                    child: OffbeatArtwork(image: artwork, size: size),
                  ),
                ),
              ),
            ),
    );
  }
}

/// The sleeve between the dock and Now Playing: the dock's sleeve squaring
/// off to the large sleeve's 10 px corners as it grows (the flight's rect
/// does the growing). Simple's dock sleeve is round (the disc); Studio's is
/// a square sleeve with 6 px corners (WI-029), so the flight starts from
/// the dock sleeve's own corners ([dockRadius]). Shows the large sleeve's
/// thumbnail, already decoded by the time the flight starts.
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
        ? OffbeatRadii.sleeveFor(child.size)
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
                OffbeatRadii.sleeveLarge,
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

/// Shown when the router is asked for a location it does not have.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({required this.location, super.key});

  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.routeNotFoundTitle, style: textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                l10n.routeNotFoundBody(location),
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
