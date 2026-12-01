import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/components/controls/controls.dart';
import '../../design/components/music/music.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/motion.dart';
import '../../design/tokens/radii.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/typography.dart';
import '../../features/home/presentation/simple/simple_home_page.dart';
import '../../features/home/presentation/studio/studio_home_page.dart';
import '../../features/settings/data/settings_providers.dart';
import '../../features/settings/domain/settings_values.dart';
import '../../l10n/app_localizations.dart';
import '../routes.dart';
import '../routes/route_table.dart' show ShellTab;
import '../shells/simple/simple_dock.dart';
import '../shells/studio/studio_dock.dart';
import 'mode_preview_samples.dart';

/// S-06 Choose your mode (artboard `AB-S06-ChooseMode`, one screen for both
/// modes; `mode-question.md` §1–§3, §6).
///
/// "Simple or Studio?", one line, and two equal answers side by side. Each
/// answer is one button: the whole card (the mode's Home in miniature, a
/// pill with the mode's name and one sentence) answers. Nothing is
/// pre-selected, even when a mode is stored from an earlier, unfinished
/// first run. One tap stores the mode and opens Music access in that mode;
/// back returns to Welcome.
class ChooseModePage extends ConsumerStatefulWidget {
  const ChooseModePage({super.key});

  /// Artboard spacing: the copy block's top padding and gap, the gap above
  /// the answers and between them.
  static const double copyTop = 28;
  static const double copyGap = 10;
  static const double answersTop = 28;
  static const double answersGap = 12;

  @override
  ConsumerState<ChooseModePage> createState() => _ChooseModePageState();
}

class _ChooseModePageState extends ConsumerState<ChooseModePage> {
  bool _answering = false;

  Future<void> _answer(AppMode mode) async {
    if (_answering) return;
    _answering = true;
    try {
      await ref.read(appModeSettingProvider.notifier).set(mode);
      if (!mounted) return;
      await context.push(AppRoutes.musicAccess);
    } catch (error) {
      // The store refused the write; nothing changed, so the person can
      // answer again.
      debugPrint('Offbeat: the mode was not stored: $error');
    } finally {
      _answering = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: OffbeatGlow(
          child: SafeArea(
            bottom: false,
            // A short screen: built whole (not lazily), so both answers
            // are always in the semantics tree; scrolls when it needs to.
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: OffbeatSpacing.s32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OffbeatTopBar(
                    onBack: () => context.pop(),
                    backLabel: l10n.controlBack,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      OffbeatSpacing.screenMargin,
                      ChooseModePage.copyTop,
                      OffbeatSpacing.screenMargin,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.chooseModeTitle,
                            style: OffbeatType.displayXl.copyWith(
                              color: c.text1,
                            ),
                          ),
                        ),
                        const SizedBox(height: ChooseModePage.copyGap),
                        Text(
                          l10n.chooseModeBody,
                          style: OffbeatType.bodyL.copyWith(
                            fontWeight: FontWeight.w400,
                            color: c.text2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      OffbeatSpacing.screenMargin,
                      ChooseModePage.answersTop,
                      OffbeatSpacing.screenMargin,
                      0,
                    ),
                    // Equal heights, as the artboard's grid row.
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ModeAnswerCard(
                              mode: AppMode.simple,
                              name: l10n.modeSimple,
                              sentence: l10n.chooseModeSimpleSentence,
                              onPressed: () => _answer(AppMode.simple),
                            ),
                          ),
                          const SizedBox(width: ChooseModePage.answersGap),
                          Expanded(
                            child: ModeAnswerCard(
                              mode: AppMode.studio,
                              name: l10n.modeStudio,
                              sentence: l10n.chooseModeStudioSentence,
                              onPressed: () => _answer(AppMode.studio),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One answer on S-06: a `surface-1` card with the mode's Home in
/// miniature, a filled pill with the mode's [name] and the [sentence]. The
/// whole card is one button for touch, keyboard and assistive technology:
/// its label is [name], its hint is [sentence]; the preview is decoration.
class ModeAnswerCard extends StatelessWidget {
  const ModeAnswerCard({
    super.key,
    required this.mode,
    required this.name,
    required this.sentence,
    required this.onPressed,
  });

  final AppMode mode;
  final String name;
  final String sentence;
  final VoidCallback? onPressed;

  /// Artboard geometry: the card's padding, the gap above the pill, the
  /// pill's height and the sentence's padding.
  static const EdgeInsets padding = EdgeInsets.fromLTRB(8, 8, 8, 16);
  static const double pillGap = 12;
  static const double pillHeight = 52;
  static const EdgeInsets sentencePadding = EdgeInsets.fromLTRB(6, 12, 6, 0);

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final c = colors.tokens;
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: name,
      semanticHint: sentence,
      excludeChildSemantics: true,
      builder: (context, states) {
        final pressed = states.contains(WidgetState.pressed);
        return FocusRing(
          visible: states.contains(WidgetState.focused),
          radius: OffbeatRadii.card,
          child: AnimatedContainer(
            duration: OffbeatMotion.micro,
            padding: padding,
            decoration: BoxDecoration(
              color: pressed ? colors.pressedSurface : c.surface1,
              borderRadius: BorderRadius.circular(OffbeatRadii.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ModeHomePreview(mode: mode),
                const SizedBox(height: pillGap),
                Container(
                  constraints: const BoxConstraints(minHeight: pillHeight),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: OffbeatSpacing.s8,
                  ),
                  decoration: ShapeDecoration(
                    color: pressed
                        ? ControlColors.pressedFill(
                            colors.primaryFill,
                            colors.onPrimaryFill,
                          )
                        : colors.primaryFill,
                    shape: OffbeatRadii.pill,
                  ),
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: OffbeatType.bodyL.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onPrimaryFill,
                    ),
                  ),
                ),
                Padding(
                  padding: sentencePadding,
                  child: Text(
                    sentence,
                    style: OffbeatType.body.copyWith(color: c.text2),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The mode's Home laid out on a 390 × 844 phone and scaled to the width
/// it is given (`mini()` in `design/gen/kit.js`): artwork corners, a
/// hairline, no touch, no focus, no semantics, no animation.
///
/// The phone is what the artboard's miniature shows (WI-054): the mode's
/// real Home layout ([SimpleHomeView], [StudioHomeView]) filled with the
/// design's sample content ([ModePreviewSamples]), under the fade and the
/// mode's dock playing Second Summer. On first run the library is still
/// empty, so the real Home would show only its empty state; the sample
/// content reads nothing (library, player, clock), so the picture is the
/// same on every phone at every hour.
class ModeHomePreview extends StatelessWidget {
  const ModeHomePreview({super.key, required this.mode});

  final AppMode mode;

  /// The phone the preview is laid out on, and its system bars (the
  /// artboards' 54 / 34).
  static const Size phone = Size(390, 844);
  static const EdgeInsets phoneInsets = EdgeInsets.only(top: 54, bottom: 34);

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final radius = BorderRadius.circular(OffbeatRadii.sleeveLarge);
    final media = MediaQuery.of(context);
    return ExcludeSemantics(
      child: ExcludeFocus(
        child: IgnorePointer(
          child: TickerMode(
            enabled: false,
            child: AspectRatio(
              aspectRatio: phone.width / phone.height,
              child: Container(
                foregroundDecoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: c.line),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: SizedBox.fromSize(
                      size: phone,
                      child: MediaQuery(
                        data: media.copyWith(
                          size: phone,
                          padding: phoneInsets,
                          viewPadding: phoneInsets,
                          viewInsets: EdgeInsets.zero,
                          textScaler: TextScaler.noScaling,
                          disableAnimations: true,
                        ),
                        child: _PreviewPhone(mode: mode),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The phone inside [ModeHomePreview]: the Home under the fade with the
/// dock on top, placed as the shells place them (`DockedShellFrame`) and as
/// the artboard draws them (the dock 22 px from the bottom). Every callback
/// does nothing; the preview ignores touch anyway.
class _PreviewPhone extends StatelessWidget {
  const _PreviewPhone({required this.mode});

  final AppMode mode;

  static void _none() {}
  static void _ignore(Object? _) {}

  @override
  Widget build(BuildContext context) {
    final (home, fadeHeight, sideMargin, bottomMargin, dock) = switch (mode) {
      AppMode.simple => (
        SimpleHomeView(
          greeting: ModePreviewSamples.greeting,
          content: ModePreviewSamples.simple,
          artworkOf: ModePreviewSamples.artworkOf,
          onSettings: _none,
          onOpenAlbum: _ignore,
          onOpenLikedSongs: _none,
          onPlayTrack: _ignore,
          onTrackOptions: _ignore,
          onFindMusic: _none,
          onScan: _none,
          onRetry: _none,
        ),
        OffbeatFade.simpleHeight,
        SimpleDock.sideMargin,
        SimpleDock.bottomMargin,
        const SimpleDock(
          currentTab: ShellTab.home,
          onTabSelected: _ignore,
          track: ModePreviewSamples.playing,
          playing: true,
          progress: ModePreviewSamples.progress,
          onOpenPlayer: _none,
          onPlayPause: _none,
        ),
      ),
      AppMode.studio => (
        StudioHomeView(
          greeting: ModePreviewSamples.greeting,
          content: ModePreviewSamples.studio,
          moods: ModePreviewSamples.moods,
          mixes: ModePreviewSamples.mixes,
          week: ModePreviewSamples.week,
          artworkOf: ModePreviewSamples.artworkOf,
          onHistory: _none,
          onSettings: _none,
          onMood: _ignore,
          onOpenAlbum: _ignore,
          onOpenLikedSongs: _none,
          onOpenMix: _ignore,
          onSeeAllNew: _none,
          onStats: _none,
          onPlayTrack: _ignore,
          onTrackOptions: _ignore,
          onFindMusic: _none,
          onScan: _none,
          onRetry: _none,
        ),
        OffbeatFade.studioHeight,
        StudioDock.sideMargin,
        StudioDock.bottomMargin,
        const StudioDock(
          currentTab: ShellTab.home,
          onTabSelected: _ignore,
          track: ModePreviewSamples.playing,
          playing: true,
          progress: ModePreviewSamples.progress,
          onOpenPlayer: _none,
          onPlayPause: _none,
          onPrevious: _none,
          onNext: _none,
        ),
      ),
    };
    return Stack(
      children: [
        Positioned.fill(child: home),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: OffbeatFade(height: fadeHeight),
        ),
        Positioned(
          left: sideMargin,
          right: sideMargin,
          bottom: bottomMargin,
          child: dock,
        ),
      ],
    );
  }
}
