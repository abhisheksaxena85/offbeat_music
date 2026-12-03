import 'package:flutter/material.dart';

import '../../tokens/colors.dart';
import '../../tokens/elevation.dart';
import '../../tokens/radii.dart';
import '../../tokens/spacing.dart';
import '../../tokens/typography.dart';
import '../controls/buttons.dart';

/// A short message on `surface-3` with the card's corners (the floating
/// shadow in the light theme) and an optional link action at its end: the
/// look of the playlist undo bar (WI-035), for the error states of WI-052
/// (a song skipped, access to the music lost, covers not saved). Screen
/// readers hear it when it appears (a live region). With large text or in
/// a narrow space the action sits under the message, at its end.
class OffbeatNoticeBar extends StatelessWidget {
  const OffbeatNoticeBar({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  }) : assert((actionLabel == null) == (onAction == null));

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Above this text scale the action goes under the message.
  static const double stackAboveScale = 1.3;

  /// Below this width (inside the padding) the action goes under the
  /// message.
  static const double stackBelowWidth = 280;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    final label = actionLabel;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface3,
          borderRadius: BorderRadius.circular(OffbeatRadii.card),
          boxShadow: theme.brightness == Brightness.light
              ? OffbeatElevation.lightFloatingShadow
              : null,
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: OffbeatSpacing.s16,
            end: label == null ? OffbeatSpacing.s16 : OffbeatSpacing.s4,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final text = Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: OffbeatSpacing.s12,
                ),
                child: Text(
                  message,
                  style: OffbeatType.body.copyWith(color: c.text1),
                ),
              );
              if (label == null) return text;
              final action = OffbeatLinkButton(
                label: label,
                onPressed: onAction,
              );
              // Large text or a narrow bar: the action goes under the
              // message, at its end, so the message keeps the full width.
              final stacked =
                  MediaQuery.textScalerOf(context).scale(1) > stackAboveScale ||
                  constraints.maxWidth < stackBelowWidth;
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: OffbeatSpacing.s12,
                      ),
                      child: text,
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: action,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: text),
                  action,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
