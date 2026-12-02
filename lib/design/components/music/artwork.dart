import 'package:flutter/material.dart';

import '../../icons/offbeat_icon.dart';
import '../../icons/offbeat_icons.dart';
import '../../tokens/colors.dart';
import '../../tokens/radii.dart';
import '../../theme/sleeve_shape.dart';

/// Square sleeve (albums, playlists, tracks) or circle (artists):
/// `design-direction.md` §4, "square is music, round is control".
enum OffbeatArtworkShape { sleeve, circle }

/// Album, playlist or artist artwork at [size] logical pixels (`kit.js`
/// `sleeve` and `face`).
///
/// - A sleeve's corners follow its size: 6 up to 64 px, 10 above
///   (`OffbeatRadii.sleeveFor`); an artist is a circle.
/// - Without an image, while it loads, or when it fails, a placeholder is
///   drawn: `surface-3` with a disc (sleeve) or person (circle) in `text-3`.
/// - The image is decoded at the size it is shown ([thumbnailOf]), so a list
///   of 60 rows holds 60 small bitmaps, not 60 full-size covers, and Flutter's
///   image cache keeps one thumbnail per source and size: rows that show the
///   same album share it.
///
/// Decorative by default (rows and cards name the item in text). Give
/// [semanticLabel] where the artwork is the only description ("Album
/// cover: Low Tide Radio").
class OffbeatArtwork extends StatelessWidget {
  const OffbeatArtwork({
    super.key,
    required this.image,
    required this.size,
    this.shape = OffbeatArtworkShape.sleeve,
    this.semanticLabel,
    this.placeholderIcon,
  });

  /// An artist photo: a circle.
  const OffbeatArtwork.artist({
    super.key,
    required this.image,
    required this.size,
    this.semanticLabel,
    this.placeholderIcon,
  }) : shape = OffbeatArtworkShape.circle;

  /// The full-size artwork, for example a `FileImage` of the cached cover.
  /// Null shows the placeholder.
  final ImageProvider? image;

  /// Edge in logical pixels.
  final double size;

  final OffbeatArtworkShape shape;
  final String? semanticLabel;

  /// Icon of the placeholder; a disc for a sleeve and a person for a circle
  /// by default (the dock disc is a round sleeve: a disc).
  final IconData? placeholderIcon;

  /// Share of the edge the placeholder's icon takes, and its limits.
  static const double placeholderIconShare = 0.4;
  static const double placeholderIconMin = 16;
  static const double placeholderIconMax = 48;

  /// [image] decoded at [size] × [devicePixelRatio] pixels (width; the
  /// height follows the image's aspect ratio). Never upscales.
  static ImageProvider thumbnailOf(
    ImageProvider image, {
    required double size,
    required double devicePixelRatio,
  }) => ResizeImage.resizeIfNeeded(
    (size * devicePixelRatio).round(),
    null,
    image,
  );

  /// Corner radius for [size] and [shape]; a sleeve's is [scale] times the
  /// §4 radius (the theme's `OffbeatSleeveShape`, S-61 "Sleeve corners";
  /// pass `OffbeatSleeveShape.scaleOf(context)`).
  static BorderRadius borderRadiusFor(
    double size,
    OffbeatArtworkShape shape, {
    double scale = 1,
  }) => BorderRadius.circular(
    shape == OffbeatArtworkShape.circle
        ? size / 2
        : OffbeatRadii.sleeveFor(size) * scale,
  );

  @override
  Widget build(BuildContext context) {
    final placeholder = _Placeholder(
      size: size,
      icon:
          placeholderIcon ??
          (shape == OffbeatArtworkShape.circle
              ? OffbeatIcons.user
              : OffbeatIcons.disc3),
    );
    final image = this.image;
    Widget content = placeholder;
    if (image != null) {
      content = Image(
        image: thumbnailOf(
          image,
          size: size,
          devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
        ),
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Keep the old cover until the next one has loaded.
        gaplessPlayback: true,
        excludeFromSemantics: true,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
            frame == null && !wasSynchronouslyLoaded ? placeholder : child,
        errorBuilder: (context, error, stackTrace) => placeholder,
      );
    }
    final clipped = ClipRRect(
      borderRadius: borderRadiusFor(
        size,
        shape,
        scale: OffbeatSleeveShape.scaleOf(context),
      ),
      child: SizedBox.square(dimension: size, child: content),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: clipped)
        : Semantics(image: true, label: label, child: clipped);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.size, required this.icon});

  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final iconSize = (size * OffbeatArtwork.placeholderIconShare).clamp(
      OffbeatArtwork.placeholderIconMin,
      OffbeatArtwork.placeholderIconMax,
    );
    return ColoredBox(
      color: c.surface3,
      child: Center(
        child: OffbeatIcon(icon, size: iconSize, color: c.text3),
      ),
    );
  }
}
