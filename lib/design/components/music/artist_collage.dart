import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import 'artwork.dart';

/// An artist's picture when there is no photo (S-22 Artist; WI-034, owner
/// decision 2026-12-01): a circle of [size] made of the artist's album
/// sleeves, newest first in [sleeves].
///
/// - Four or more sleeves: the first four as a 2 × 2 grid of square cells
///   (no corners, so no gaps inside the circle), reading order.
/// - One to three: the first fills the circle.
/// - None: the artist placeholder ([OffbeatArtwork.artist]).
///
/// A sleeve that is null, still loading or fails to load leaves its cell
/// `surface-3`. Decorative unless [semanticLabel] is given (the artist's
/// name, where the picture stands for the artist).
class OffbeatArtistCollage extends StatelessWidget {
  const OffbeatArtistCollage({
    super.key,
    required this.sleeves,
    required this.size,
    this.semanticLabel,
  });

  final List<ImageProvider?> sleeves;
  final double size;
  final String? semanticLabel;

  /// Sleeves needed for the grid.
  static const int gridCount = 4;

  @override
  Widget build(BuildContext context) {
    final Widget picture;
    if (sleeves.length < gridCount) {
      picture = OffbeatArtwork.artist(
        image: sleeves.isEmpty ? null : sleeves.first,
        size: size,
      );
    } else {
      final cell = size / 2;
      Widget at(int i) => _Cell(image: sleeves[i], size: cell);
      picture = ClipOval(
        child: SizedBox.square(
          dimension: size,
          child: Column(
            children: [
              Row(children: [at(0), at(1)]),
              Row(children: [at(2), at(3)]),
            ],
          ),
        ),
      );
    }
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: picture)
        : Semantics(
            image: true,
            label: label,
            child: ExcludeSemantics(child: picture),
          );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.image, required this.size});

  final ImageProvider? image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final empty = ColoredBox(
      color: c.surface3,
      child: SizedBox.square(dimension: size),
    );
    final image = this.image;
    if (image == null) return empty;
    return Image(
      image: OffbeatArtwork.thumbnailOf(
        image,
        size: size,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      ),
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          frame == null && !wasSynchronouslyLoaded ? empty : child,
      errorBuilder: (context, error, stackTrace) => empty,
    );
  }
}
