import 'package:flutter/material.dart';

import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/eq_preset.dart';

/// What the Studio tab shows: the equalizer's curve and each tool's
/// current value, as text.
final class StudioHubValues {
  const StudioHubValues({
    required this.eqGainsDb,
    required this.equalizer,
    required this.crossfade,
    required this.sleepTimer,
    required this.speed,
    this.output,
  });

  /// The equalizer's gain per band, low to high (`EqPreset.bandCount`).
  final List<double> eqGainsDb;

  /// The line under "Equalizer" ("Off").
  final String equalizer;

  /// "6 seconds" or "Off".
  final String crossfade;

  /// "Off", the time left ("24 min") or "Track end".
  final String sleepTimer;

  /// "Normal" or "1.25×".
  final String speed;

  /// The output's name; null shows the tile without a line (WI-044 names
  /// the output).
  final String? output;
}

/// Where the Studio tab's cards go.
final class StudioHubActions {
  const StudioHubActions({
    required this.onEqualizer,
    required this.onCrossfade,
    required this.onSleepTimer,
    required this.onOutput,
    required this.onSpeed,
    required this.onCarMode,
    required this.onVisualizer,
  });

  final VoidCallback onEqualizer;
  final VoidCallback onCrossfade;
  final VoidCallback onSleepTimer;
  final VoidCallback onOutput;
  final VoidCallback onSpeed;
  final VoidCallback onCarMode;
  final VoidCallback onVisualizer;
}

/// The Studio tab (S-14, `B-S14-Studio`; WI-040): the display-m heading,
/// the equalizer preview card (its seven bands as small sliders) and a
/// two-column grid of tools: Crossfade, Sleep timer, Output, Speed, Car
/// mode, Visualizer (WI-060; hidden before it, ADR-008).
///
/// The artboard fills the bands in the accent; `design-direction.md` §2.2
/// does not list them among the accent's places, so they are `text-2`.
class StudioHubView extends StatelessWidget {
  const StudioHubView({super.key, required this.values, required this.actions});

  final StudioHubValues values;
  final StudioHubActions actions;

  /// The heading's padding (`padding: 4px 20px 12px`).
  static const EdgeInsets headingPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s4,
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s12,
  );

  /// Between the cards (`gap: 8px`, and the grid's `padding-top: 8px`).
  static const double gap = OffbeatSpacing.s8;

  /// Space between the end of the content and the bottom of the screen
  /// (`padding-bottom: 172px`, 22 of it the dock's margin).
  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;

    final tiles = [
      StudioHubTile(
        icon: OffbeatIcons.blend,
        title: l10n.studioHubCrossfade,
        subtitle: values.crossfade,
        onPressed: actions.onCrossfade,
      ),
      StudioHubTile(
        icon: OffbeatIcons.moon,
        title: l10n.studioHubSleepTimer,
        subtitle: values.sleepTimer,
        onPressed: actions.onSleepTimer,
      ),
      StudioHubTile(
        icon: OffbeatIcons.speaker,
        title: l10n.studioHubOutput,
        subtitle: values.output,
        onPressed: actions.onOutput,
      ),
      StudioHubTile(
        icon: OffbeatIcons.gauge,
        title: l10n.studioHubSpeed,
        subtitle: values.speed,
        onPressed: actions.onSpeed,
      ),
      StudioHubTile(
        icon: OffbeatIcons.car,
        title: l10n.studioHubCarMode,
        subtitle: l10n.studioHubCarModeBody,
        onPressed: actions.onCarMode,
      ),
      StudioHubTile(
        icon: OffbeatIcons.audioLines,
        title: l10n.studioHubVisualizer,
        subtitle: l10n.studioHubVisualizerBody,
        onPressed: actions.onVisualizer,
      ),
    ];

    return ColoredBox(
      color: c.bg,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top,
              bottom: OffbeatDockGeometry.bottomOf(context) + dockClearance,
            ),
            sliver: SliverList.list(
              children: [
                Padding(
                  padding: headingPadding,
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.studioHubTitle,
                      style: OffbeatType.displayM.copyWith(color: c.text1),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OffbeatSpacing.screenMargin,
                  ),
                  child: StudioHubEqCard(
                    title: l10n.studioHubEqualizer,
                    subtitle: values.equalizer,
                    gainsDb: values.eqGainsDb,
                    onPressed: actions.onEqualizer,
                  ),
                ),
                for (var i = 0; i < tiles.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      OffbeatSpacing.screenMargin,
                      gap,
                      OffbeatSpacing.screenMargin,
                      0,
                    ),
                    // Both tiles of a row take the taller one's height, as
                    // the artboard's grid rows do.
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[i]),
                          const SizedBox(width: gap),
                          Expanded(
                            child: i + 1 < tiles.length
                                ? tiles[i + 1]
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The equalizer preview (`B-S14-Studio`): a `surface-1` card with 14 px
/// corners, padded 16: "Equalizer" (title), its state (label, `text-2`)
/// and a chevron, then the seven bands 56 tall. One link to the Equalizer.
class StudioHubEqCard extends StatelessWidget {
  const StudioHubEqCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.gainsDb,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final List<double> gainsDb;
  final VoidCallback onPressed;

  static const double padding = OffbeatSpacing.s16;
  static const double gap = OffbeatSpacing.s12;
  static const double chevronSize = 20;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: true,
      semanticLabel: '$title. $subtitle',
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatRadii.card,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: states.contains(WidgetState.pressed)
                ? c.surface2
                : c.surface1,
            borderRadius: BorderRadius.circular(OffbeatRadii.card),
          ),
          child: Padding(
            padding: const EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: OffbeatType.title.copyWith(color: c.text1),
                          ),
                          const SizedBox(height: 1),
                          Text(subtitle, style: _subtitleStyle(c)),
                        ],
                      ),
                    ),
                    OffbeatIcon(
                      OffbeatIcons.chevronRight,
                      size: chevronSize,
                      color: c.text3,
                    ),
                  ],
                ),
                const SizedBox(height: gap),
                StudioHubEqBands(
                  gainsDb: gainsDb,
                  track: c.surface3,
                  fill: c.text2,
                  knob: c.text1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The preview's seven bands, 2 apart: a 2 px track down the middle of
/// each, a 4 px bar from the centre line to the gain (±12 dB fill the
/// 56 px) and a 10 px knob on the gain. Hidden from screen readers: the
/// card says what the equalizer does.
class StudioHubEqBands extends StatelessWidget {
  const StudioHubEqBands({
    super.key,
    required this.gainsDb,
    required this.track,
    required this.fill,
    required this.knob,
  });

  final List<double> gainsDb;
  final Color track;
  final Color fill;
  final Color knob;

  static const double height = 56;
  static const double bandGap = 2;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _EqBandsPainter(
          gainsDb: gainsDb,
          track: track,
          fill: fill,
          knob: knob,
        ),
      ),
    ),
  );
}

class _EqBandsPainter extends CustomPainter {
  _EqBandsPainter({
    required this.gainsDb,
    required this.track,
    required this.fill,
    required this.knob,
  });

  final List<double> gainsDb;
  final Color track;
  final Color fill;
  final Color knob;

  static const double trackWidth = 2;
  static const double fillWidth = 4;
  static const double knobSize = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final count = gainsDb.length;
    if (count == 0) return;
    final bandWidth =
        (size.width - StudioHubEqBands.bandGap * (count - 1)) / count;
    final middle = size.height / 2;
    final perDb = middle / EqPreset.maxGainDb;
    for (var i = 0; i < count; i++) {
      final x = i * (bandWidth + StudioHubEqBands.bandGap) + bandWidth / 2;
      final gain = gainsDb[i].clamp(-EqPreset.maxGainDb, EqPreset.maxGainDb);
      final y = middle - gain * perDb;
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(
              x - trackWidth / 2,
              0,
              x + trackWidth / 2,
              size.height,
            ),
            const Radius.circular(trackWidth / 2),
          ),
          Paint()..color = track,
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(
              x - fillWidth / 2,
              y < middle ? y : middle,
              x + fillWidth / 2,
              y < middle ? middle : y,
            ),
            const Radius.circular(fillWidth / 2),
          ),
          Paint()..color = fill,
        )
        ..drawCircle(Offset(x, y), knobSize / 2, Paint()..color = knob);
    }
  }

  @override
  bool shouldRepaint(_EqBandsPainter old) =>
      old.track != track ||
      old.fill != fill ||
      old.knob != knob ||
      !_sameGains(old.gainsDb, gainsDb);

  static bool _sameGains(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// A tool tile (`B-S14-Studio` grid): `surface-1`, 14 px corners, padded
/// 14, at least 92 tall: a 22 px icon in `text-2` at the top, the title
/// (body-l) and its value (label, `text-2`) at the bottom. One link.
class StudioHubTile extends StatelessWidget {
  const StudioHubTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onPressed,
    this.subtitle,
  });

  final IconData icon;
  final String title;

  /// Null: the title alone.
  final String? subtitle;
  final VoidCallback onPressed;

  static const double padding = 14;
  static const double minHeight = 92;
  static const double iconSize = 22;
  static const double gap = 10;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final subtitle = this.subtitle;
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: true,
      semanticLabel: subtitle == null ? title : '$title. $subtitle',
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatRadii.card,
        child: Container(
          constraints: const BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: states.contains(WidgetState.pressed)
                ? c.surface2
                : c.surface1,
            borderRadius: BorderRadius.circular(OffbeatRadii.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OffbeatIcon(icon, size: iconSize, color: c.text2),
              const SizedBox(height: gap),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: OffbeatType.bodyL.copyWith(color: c.text1),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(subtitle, style: _subtitleStyle(c)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The artboard's values: label size and line, weight 400, `text-2`.
TextStyle _subtitleStyle(OffbeatColors c) =>
    OffbeatType.label.copyWith(fontWeight: FontWeight.w400, color: c.text2);
