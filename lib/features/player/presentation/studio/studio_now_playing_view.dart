import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/music/seek_bar.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/sleep_timer_providers.dart';
import '../../domain/audio_output.dart';
import '../../domain/sleep_timer_state.dart';
import '../shared/cast_picker_controller.dart';
import '../shared/now_playing_controller.dart';
import '../shared/now_playing_page.dart';
import '../shared/now_playing_parts.dart';
import '../shared/sleep_timer_controller.dart';

/// Studio's Now Playing (`B-S30-NowPlaying`): the shared skeleton with the
/// 280 px sleeve; under the title the quality and output chips; the
/// waveform seek (the plain bar until the track's waveform is ready); under
/// the transport the lyric line and the tools row (Up next, Output, Timer,
/// Equalizer, Visualizer; WI-060 showed the Visualizer, hidden by ADR-008
/// before).
class StudioNowPlayingView extends ConsumerWidget {
  const StudioNowPlayingView({
    super.key,
    required this.track,
    required this.navigation,
  });

  final NowPlayingTrack track;
  final NowPlayingNavigation navigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sleepState =
        ref.watch(sleepTimerStateProvider).value ?? const SleepTimerOff();
    final sleepLeft = ref.watch(sleepTimerRemainingProvider).value;
    return NowPlayingSkeleton(
      metrics: NowPlayingMetrics.studio,
      track: track,
      seek: NowPlayingSeek(
        builder: (context, position, duration, onChangeEnd) => Consumer(
          builder: (context, ref, _) => OffbeatSeekBar.waveform(
            waveform: ref.watch(nowPlayingWaveformProvider),
            position: position,
            duration: duration,
            onChangeEnd: duration > Duration.zero ? onChangeEnd : null,
          ),
        ),
      ),
      onClose: navigation.close,
      onSwipeUp: navigation.openUpNext,
      onOpenSource: navigation.openSource,
      onOpenArtist: navigation.openArtist,
      onMoreOptions: navigation.moreOptions,
      afterTitle: StudioNowPlayingChips(navigation: navigation),
      below: Padding(
        padding: const EdgeInsets.only(bottom: OffbeatSpacing.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OffbeatSpacing.screenMargin,
              ),
              child: StudioLyricLine(onPressed: navigation.openLyrics),
            ),
            const SizedBox(height: OffbeatSpacing.s12),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OffbeatSpacing.s12,
              ),
              child: Row(
                children: [
                  StudioTool(
                    icon: OffbeatIcons.listMusic,
                    label: l10n.nowPlayingUpNext,
                    onPressed: navigation.openUpNext,
                  ),
                  StudioTool(
                    icon: OffbeatIcons.speaker,
                    label: l10n.nowPlayingToolOutput,
                    onPressed: navigation.openOutput,
                  ),
                  // WI-038: the time left while a sleep timer runs.
                  StudioTool(
                    icon: OffbeatIcons.moon,
                    label: sleepTimerToolLabel(sleepState, sleepLeft, l10n),
                    semanticLabel: sleepState is SleepTimerOff
                        ? null
                        : '${l10n.upNextSleepTimer}, '
                              '${sleepTimerSummary(sleepState, sleepLeft, l10n)}',
                    onPressed: navigation.openSleepTimer,
                  ),
                  StudioTool(
                    icon: OffbeatIcons.slidersVertical,
                    label: l10n.nowPlayingToolEqualizer,
                    onPressed: navigation.openEqualizer,
                  ),
                  StudioTool(
                    icon: OffbeatIcons.audioLines,
                    label: l10n.nowPlayingToolVisualizer,
                    onPressed: navigation.openVisualizer,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The chips row (`B-S30`: 10 below the title, 32 tall): the quality chip
/// (opens Track info) and the output chip (opens Output; the Cast device's
/// name and icon while casting, WI-063). The quality chip
/// is left out when the file's format is not one it names.
class StudioNowPlayingChips extends ConsumerWidget {
  const StudioNowPlayingChips({super.key, required this.navigation});

  final NowPlayingNavigation navigation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final quality = ref.watch(nowPlayingQualityProvider);
    final output = ref.watch(nowPlayingOutputProvider);
    final castTarget = ref.watch(nowPlayingCastTargetProvider);
    final qualityText = quality == null ? null : qualityLabel(l10n, quality);
    final outputText = castTarget == null
        ? outputLabel(l10n, output)
        : l10n.nowPlayingOutputCast(castTarget.name);
    return Padding(
      padding: const EdgeInsets.only(
        top: NowPlayingMetrics.studioChipsTop,
        left: OffbeatSpacing.screenMargin,
        right: OffbeatSpacing.screenMargin,
      ),
      // The 28 px chips sit in 48 px targets, centred where the artboard
      // draws its 32 px row.
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: OffbeatPressable.minTarget,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            spacing: OffbeatSpacing.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (qualityText != null)
                StudioInfoChip(
                  key: const ValueKey('StudioNowPlayingChips.quality'),
                  label: qualityText,
                  semanticLabel: l10n.nowPlayingTrackInfo(qualityText),
                  onPressed: navigation.openTrackInfo,
                ),
              StudioInfoChip(
                key: const ValueKey('StudioNowPlayingChips.output'),
                icon: castTarget != null
                    ? castDeviceIcon(castTarget)
                    : switch (output.kind) {
                        AudioOutputKind.wired ||
                        AudioOutputKind.bluetooth => OffbeatIcons.headphones,
                        AudioOutputKind.speaker => OffbeatIcons.smartphone,
                        AudioOutputKind.usb ||
                        AudioOutputKind.other => OffbeatIcons.speaker,
                      },
                label: outputText,
                semanticLabel: l10n.nowPlayingOutputLabel(outputText),
                onPressed: navigation.openOutput,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "FLAC 24-bit / 96 kHz", "MP3 320 kbps / 44.1 kHz", or less when the
  /// scan read less.
  static String qualityLabel(AppLocalizations l10n, NowPlayingQuality q) {
    final format = q.quality.format.label;
    final bits = q.quality.bitDepth;
    final kbps = q.quality.kbps;
    final base = bits != null
        ? l10n.albumQualityBitDepth(format, bits)
        : kbps != null
        ? l10n.albumQualityBitrate(format, kbps)
        : format;
    final rate = q.kiloHertz;
    return rate == null ? base : l10n.nowPlayingQualityWithRate(base, rate);
  }

  /// The output chip's words: a Bluetooth or USB device's own name, else
  /// what kind of output it is.
  static String outputLabel(AppLocalizations l10n, AudioOutput output) =>
      switch (output.kind) {
        AudioOutputKind.speaker => l10n.nowPlayingOutputSpeaker,
        AudioOutputKind.wired => l10n.nowPlayingOutputWired,
        AudioOutputKind.bluetooth =>
          output.name ?? l10n.nowPlayingOutputBluetooth,
        AudioOutputKind.usb => output.name ?? l10n.nowPlayingOutputUsb,
        AudioOutputKind.other => l10n.nowPlayingOutputOther,
      };
}

/// One chip of the row (`B-S30` `pillB`): a 28 px outlined pill (1 px
/// `line`), micro type in `text-2`, an optional 14 px icon, in a 48 px
/// target.
class StudioInfoChip extends StatelessWidget {
  const StudioInfoChip({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final IconData? icon;

  static const double height = 28;
  static const double iconSize = 14;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final icon = this.icon;
    return OffbeatPressable(
      onPressed: onPressed,
      isLink: true,
      semanticLabel: semanticLabel,
      excludeChildSemantics: true,
      builder: (context, states) => Center(
        widthFactor: 1,
        heightFactor: 1,
        child: FocusRing(
          visible: states.contains(WidgetState.focused),
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            constraints: const BoxConstraints(minHeight: height),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: ShapeDecoration(
              color: states.contains(WidgetState.pressed)
                  ? colors.pressedSurface
                  : null,
              shape: StadiumBorder(side: BorderSide(color: t.line)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  OffbeatIcon(icon, size: iconSize, color: t.text2),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: OffbeatType.micro.copyWith(color: t.text2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The lyric line (`B-S30`): a 52 px `surface-1` panel with 14 px corners,
/// a microphone and the line sung now (synced lyrics follow the song; plain
/// lyrics show their first line; none: "No lyrics for this song"). Opens
/// Lyrics. The icon is `text-2`: §2.2 gives the accent to the current lyric
/// line in the Lyrics sheet, not to this icon.
class StudioLyricLine extends ConsumerWidget {
  const StudioLyricLine({super.key, this.onPressed});

  final VoidCallback? onPressed;

  static const double height = 52;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final preview = ref.watch(nowPlayingLyricPreviewProvider);
    final line = preview.line;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: l10n.nowPlayingOpenLyrics,
      semanticHint: line ?? (preview.loading ? null : l10n.nowPlayingNoLyrics),
      excludeChildSemantics: true,
      builder: (context, states) => FocusRing(
        visible: states.contains(WidgetState.focused),
        radius: OffbeatRadii.card,
        child: AnimatedContainer(
          duration: OffbeatMotion.micro,
          constraints: const BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: ShapeDecoration(
            color: states.contains(WidgetState.pressed)
                ? colors.pressedSurface
                : t.surface1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(OffbeatRadii.card),
            ),
          ),
          child: Row(
            children: [
              OffbeatIcon(OffbeatIcons.micVocal, size: 20, color: t.text2),
              const SizedBox(width: OffbeatSpacing.s12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: OffbeatMotion.micro,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    line ?? (preview.loading ? '' : l10n.nowPlayingNoLyrics),
                    key: ValueKey(line ?? preview.loading),
                    style: OffbeatType.label.copyWith(
                      color: line == null ? t.text2 : t.text1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tool of the row (`B-S30`): a 20 px icon over its micro label in
/// `text-2`, 56 px tall, sharing the row equally.
class StudioTool extends StatelessWidget {
  const StudioTool({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
  });

  final IconData icon;
  final String label;

  /// Replaces [label] for screen readers (the Timer tool while it runs).
  final String? semanticLabel;
  final VoidCallback? onPressed;

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return Expanded(
      child: OffbeatPressable(
        onPressed: onPressed,
        semanticLabel: semanticLabel ?? label,
        excludeChildSemantics: true,
        builder: (context, states) => FocusRing(
          visible: states.contains(WidgetState.focused),
          radius: OffbeatRadii.card,
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            constraints: const BoxConstraints(minHeight: height),
            decoration: ShapeDecoration(
              color: states.contains(WidgetState.pressed)
                  ? colors.pressedSurface
                  : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(OffbeatRadii.card),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OffbeatIcon(icon, size: 20, color: t.text2),
                const SizedBox(height: OffbeatSpacing.s4),
                Text(
                  label,
                  style: OffbeatType.micro.copyWith(color: t.text2),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
