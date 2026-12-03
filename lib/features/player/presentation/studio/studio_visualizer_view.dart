import 'package:flutter/material.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../shared/now_playing_controller.dart';
import '../../../library/presentation/shared/display_names.dart';

/// The design's sizes (`B-S39-Visualizer`).
abstract final class VisualizerMetrics {
  /// The close button's row: `padding: 0 8px`, the button at the right.
  static const double closeInset = OffbeatSpacing.s8;

  /// The track line: `gap: 14px; padding: 0 20px 12px`.
  static const double trackGap = 14;
  static const double trackBottom = OffbeatSpacing.s12;

  /// Title and artist: `gap: 2px`.
  static const double titleGap = 2;

  /// The play / pause button: 60 px, 26 px glyph; when paused its corners
  /// are Now Playing's 24 on 76, scaled.
  static const double playSize = 60;
  static const double playGlyph = 26;
  static const double playPausedRadius = 19;
}

/// What S-39 shows besides the bars.
final class VisualizerValues {
  const VisualizerValues({required this.track, required this.playing});

  /// Null when nothing plays (the bars rest; no track line).
  final NowPlayingTrack? track;
  final bool playing;
}

/// What S-39's controls do.
final class VisualizerActions {
  const VisualizerActions({required this.onClose, required this.onPlayPause});

  final VoidCallback onClose;
  final VoidCallback onPlayPause;
}

/// Studio's full-screen Visualizer (S-39, `B-S39-Visualizer`; WI-060), on
/// the frame's glow under the status bar: the close button at the top
/// right, [bars] filling the middle, and the track line at the bottom (the
/// title in display-m and the artist in body `text-2`, one line each, and
/// the 60 px play / pause in the primary fill).
class StudioVisualizerView extends StatelessWidget {
  const StudioVisualizerView({
    super.key,
    required this.values,
    required this.actions,
    required this.bars,
  });

  final VisualizerValues values;
  final VisualizerActions actions;

  /// The bars (`VisualizerBars`), hidden from screen readers.
  final Widget bars;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final track = values.track;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VisualizerMetrics.closeInset,
            ),
            child: Align(
              alignment: Alignment.centerRight,
              child: OffbeatIconButton(
                icon: OffbeatIcons.x,
                semanticLabel: l10n.visualizerClose,
                onPressed: actions.onClose,
              ),
            ),
          ),
          Expanded(child: bars),
          if (track != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                0,
                OffbeatSpacing.screenMargin,
                VisualizerMetrics.trackBottom,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.title,
                          style: OffbeatType.displayM.copyWith(color: c.text1),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        ...[
                          const SizedBox(height: VisualizerMetrics.titleGap),
                          Text(
                            displayArtist(track.artist, l10n),
                            style: OffbeatType.body.copyWith(color: c.text2),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: VisualizerMetrics.trackGap),
                  OffbeatPlayPauseButton(
                    playing: values.playing,
                    onPressed: actions.onPlayPause,
                    playLabel: l10n.controlPlay,
                    pauseLabel: l10n.controlPause,
                    diameter: VisualizerMetrics.playSize,
                    glyphSize: VisualizerMetrics.playGlyph,
                    squaredRadius: VisualizerMetrics.playPausedRadius,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
