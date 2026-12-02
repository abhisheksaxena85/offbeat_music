import 'package:flutter/material.dart';

import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/rows.dart';
import '../../../../design/components/controls/sections.dart';
import '../../../../design/components/controls/segmented.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/components/music/dock_parts.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/fixed_accent.dart';
import '../../domain/settings_values.dart';
import '../shared/settings_parts.dart';

/// What Appearance shows ([AppearancePage] reads it from the settings).
final class AppearanceValues {
  const AppearanceValues({
    required this.themeMode,
    required this.accentSource,
    required this.fixedAccent,
    required this.trueBlack,
    required this.reduceMotion,
    required this.sleeveCorners,
  });

  final ThemeMode themeMode;
  final AccentSource accentSource;
  final FixedAccent fixedAccent;
  final bool trueBlack;
  final bool reduceMotion;
  final SleeveCorners sleeveCorners;
}

/// What Appearance's controls do; each stores its setting at once and the
/// app follows live.
final class AppearanceActions {
  const AppearanceActions({
    required this.onBack,
    required this.onTheme,
    required this.onAccentSource,
    required this.onFixedAccent,
    required this.onTrueBlack,
    required this.onReduceMotion,
    required this.onSleeveCorners,
  });

  final VoidCallback onBack;
  final ValueChanged<ThemeMode> onTheme;
  final ValueChanged<AccentSource> onAccentSource;
  final ValueChanged<FixedAccent> onFixedAccent;
  final ValueChanged<bool> onTrueBlack;
  final ValueChanged<bool> onReduceMotion;
  final ValueChanged<SleeveCorners> onSleeveCorners;
}

/// The name a fixed colour is read out by.
String fixedAccentName(FixedAccent accent, AppLocalizations l10n) =>
    switch (accent) {
      FixedAccent.brass => l10n.appearanceBrass,
      FixedAccent.periwinkle => l10n.appearancePeriwinkle,
      FixedAccent.coral => l10n.appearanceCoral,
      FixedAccent.mint => l10n.appearanceMint,
    };

/// Studio's Appearance (S-61 `B-S61-Appearance`), WI-039: "Appearance" in
/// display-m; Theme (System, Dark, Light); Accent colour: From the artwork
/// or One fixed colour (its four swatches beside it), and, while a fixed
/// colour is chosen, a "Colour" row to pick one of the four (48 px
/// targets; the artboard's 20 px swatches are too small to tap); Display:
/// True black background, Reduce motion; Sleeve corners (Square, Soft,
/// Round). Every change shows at once.
///
/// The radio marks are `text-1`, not the artboard's accent: §2.2 does not
/// allow the accent on a radio.
class StudioAppearanceView extends StatelessWidget {
  const StudioAppearanceView({
    super.key,
    required this.values,
    required this.actions,
  });

  final AppearanceValues values;
  final AppearanceActions actions;

  static const double dockClearance = 172 - OffbeatDockGeometry.bottomMargin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final fixed = values.accentSource == AccentSource.fixed;
    return ColoredBox(
      color: t.bg,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top,
          bottom: OffbeatDockGeometry.bottomOf(context) + dockClearance,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OffbeatTopBar(onBack: actions.onBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                0,
                OffbeatSpacing.screenMargin,
                14,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.settingsAppearance,
                  style: OffbeatType.displayM.copyWith(color: t.text1),
                ),
              ),
            ),
            SettingsCaption(l10n.settingsTheme, first: true),
            SettingsThemeControl(
              themeMode: values.themeMode,
              onChanged: actions.onTheme,
            ),
            SettingsCaption(l10n.appearanceAccent),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: l10n.appearanceAccent,
              child: OffbeatGroup(
                children: [
                  AppearanceRadioRow(
                    label: l10n.appearanceFromArtwork,
                    subtitle: l10n.appearanceFromArtworkBody,
                    checked: !fixed,
                    onPressed: () =>
                        actions.onAccentSource(AccentSource.artwork),
                  ),
                  AppearanceRadioRow(
                    label: l10n.appearanceFixed,
                    checked: fixed,
                    onPressed: () => actions.onAccentSource(AccentSource.fixed),
                    trailing: ExcludeSemantics(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (i, accent) in FixedAccent.values.indexed)
                            Padding(
                              padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                              child: AppearanceSwatch(
                                color: accent.dark,
                                size: AppearanceSwatch.previewSize,
                                selected: fixed && accent == values.fixedAccent,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (fixed)
                    AppearanceColourRow(
                      selected: values.fixedAccent,
                      onChanged: actions.onFixedAccent,
                    ),
                ],
              ),
            ),
            SettingsCaption(l10n.appearanceDisplay),
            OffbeatGroup(
              children: [
                OffbeatSwitchRow(
                  label: l10n.appearanceTrueBlack,
                  subtitle: l10n.appearanceTrueBlackBody,
                  value: values.trueBlack,
                  onChanged: actions.onTrueBlack,
                ),
                OffbeatSwitchRow(
                  label: l10n.appearanceReduceMotion,
                  subtitle: l10n.appearanceReduceMotionBody,
                  value: values.reduceMotion,
                  onChanged: actions.onReduceMotion,
                ),
              ],
            ),
            SettingsCaption(l10n.appearanceSleeveCorners),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OffbeatSpacing.screenMargin,
              ),
              child: OffbeatSegmentedControl<SleeveCorners>(
                semanticLabel: l10n.appearanceSleeveCorners,
                selected: values.sleeveCorners,
                onChanged: actions.onSleeveCorners,
                segments: [
                  OffbeatSegment(SleeveCorners.square, l10n.appearanceSquare),
                  OffbeatSegment(SleeveCorners.soft, l10n.appearanceSoft),
                  OffbeatSegment(SleeveCorners.round, l10n.appearanceRound),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A choice row of the accent group (`min-height: 60px; padding: 8px
/// 16px`): a 22 px radio (2 px ring; a 10 px dot when chosen) 12 before the
/// label (body-l) and optional sub-line, [trailing] at the end. Read out as
/// a radio button.
class AppearanceRadioRow extends StatelessWidget {
  const AppearanceRadioRow({
    super.key,
    required this.label,
    required this.checked,
    required this.onPressed,
    this.subtitle,
    this.trailing,
  });

  final String label;
  final bool checked;
  final VoidCallback onPressed;
  final String? subtitle;
  final Widget? trailing;

  static const double minHeight = 60;
  static const double radio = 22;
  static const double dot = 10;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return OffbeatPressable(
      checked: checked,
      inMutuallyExclusiveGroup: true,
      semanticLabel: subtitle == null ? label : '$label\n$subtitle',
      excludeChildSemantics: true,
      onPressed: checked ? () {} : onPressed,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: 0,
        offset: OffbeatRowMetrics.focusOffset,
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: OffbeatSpacing.s16,
            vertical: OffbeatSpacing.s8,
          ),
          color: states.contains(WidgetState.pressed)
              ? colors.pressedSurface
              : Colors.transparent,
          child: Row(
            children: [
              Container(
                width: radio,
                height: radio,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  shape: CircleBorder(
                    side: BorderSide(
                      color: checked ? t.text1 : t.text3,
                      width: 2,
                    ),
                  ),
                ),
                child: checked
                    ? Container(
                        width: dot,
                        height: dot,
                        decoration: ShapeDecoration(
                          color: t.text1,
                          shape: const CircleBorder(),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: OffbeatRowMetrics.gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: OffbeatType.bodyL.copyWith(color: t.text1),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: OffbeatRowMetrics.lineGap),
                      Text(
                        subtitle!,
                        style: OffbeatType.label.copyWith(
                          fontWeight: FontWeight.w400,
                          color: t.text2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: OffbeatRowMetrics.gap),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A colour dot: [color] in a circle, [size] across; [selected] adds a
/// 2 px `text-1` ring 2 px outside it, drawn over the space around the dot
/// (it takes no room, so the row keeps the artboard's widths).
class AppearanceSwatch extends StatelessWidget {
  const AppearanceSwatch({
    super.key,
    required this.color,
    required this.size,
    this.selected = false,
  });

  final Color color;
  final double size;
  final bool selected;

  /// The artboard's swatches beside "One fixed colour".
  static const double previewSize = 20;

  /// The picker's swatches.
  static const double pickSize = 28;

  /// Gap between the dot and its ring, and the ring's width.
  static const double ringGap = 2;
  static const double ringWidth = 2;

  @override
  Widget build(BuildContext context) {
    final t = ControlColors.of(context).tokens;
    const reach = ringGap + ringWidth;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: color,
                shape: const CircleBorder(),
              ),
            ),
          ),
          if (selected)
            Positioned(
              left: -reach,
              top: -reach,
              right: -reach,
              bottom: -reach,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: CircleBorder(
                    side: BorderSide(color: t.text1, width: ringWidth),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Colour", shown while "One fixed colour" is chosen: the four colours as
/// 48 px radio buttons (28 px dots), read out by name.
class AppearanceColourRow extends StatelessWidget {
  const AppearanceColourRow({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final FixedAccent selected;
  final ValueChanged<FixedAccent> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.s16 + AppearanceRadioRow.radio + OffbeatRowMetrics.gap,
        OffbeatSpacing.s4,
        OffbeatSpacing.s12,
        OffbeatSpacing.s4,
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: OffbeatSpacing.s4,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: OffbeatSpacing.s8),
            child: Text(
              l10n.appearanceColour,
              style: OffbeatType.body.copyWith(color: t.text2),
            ),
          ),
          for (final accent in FixedAccent.values)
            OffbeatPressable(
              checked: accent == selected,
              inMutuallyExclusiveGroup: true,
              semanticLabel: fixedAccentName(accent, l10n),
              excludeChildSemantics: true,
              onPressed: () {
                if (accent != selected) onChanged(accent);
              },
              builder: (context, states) => FocusRing(
                visible: states.contains(WidgetState.focused),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppearanceSwatch(
                    color: accent.dark,
                    size: AppearanceSwatch.pickSize,
                    selected: accent == selected,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
