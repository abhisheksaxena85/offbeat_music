import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:intl/intl.dart' show NumberFormat;

import '../../design/components/controls/controls.dart';
import '../../design/tokens/motion.dart';
import '../../design/tokens/radii.dart';
import '../../design/icons/offbeat_icon.dart';
import '../../design/icons/offbeat_icons.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/typography.dart';
import '../../features/settings/data/settings_providers.dart';
import '../../features/settings/domain/settings_values.dart';
import '../../l10n/app_localizations.dart';
import '../routes.dart';
import 'music_access_controller.dart';

/// S-03 Music access (artboards `A-S03-MusicAccess`, `B-S03-MusicAccess`),
/// in the mode chosen on S-06.
///
/// The two artboards differ only in where "Not now" and "Continue" lead
/// (that mode's Home), so there is one layout; the stored mode picks the
/// Home. Steps ([MusicAccessController]): the reason with "Allow access" and
/// "Not now"; after a refusal, what happened with "Open settings" and "Not
/// now" (not on the artboards, WI-026 AC3; the copy was approved by the
/// owner on 2026-12-01). Coming back from the settings checks access again.
/// Back returns to the mode question.
class MusicAccessPage extends ConsumerStatefulWidget {
  const MusicAccessPage({super.key});

  /// Artboard spacing: the content's top padding and gap, the extra space
  /// above the heading and the list, the list's gap, the icon circle, the
  /// icons, and the actions' gap.
  static const double contentTop = 28;
  static const double contentGap = 16;
  static const double extraGap = 8;
  static const double pointGap = 12;
  static const double badgeSize = 88;
  static const double badgeIconSize = 36;
  static const double checkSize = 20;
  static const double actionsGap = 6;

  @override
  ConsumerState<MusicAccessPage> createState() => _MusicAccessPageState();
}

class _MusicAccessPageState extends ConsumerState<MusicAccessPage> {
  late final AppLifecycleListener _lifecycle;

  MusicAccessController get _controller =>
      ref.read(musicAccessControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _controller.recheck());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// "Not now" / "Continue": finishes first run and opens the mode's Home,
  /// with no way back into first run.
  Future<void> _goHome() async {
    await _controller.finish();
    if (!mounted) return;
    final mode = ref.read(appModeSettingProvider) ?? AppMode.simple;
    context.go(switch (mode) {
      AppMode.simple => AppRoutes.simpleHome,
      AppMode.studio => AppRoutes.studioHome,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = theme.extension<OffbeatColors>()!;
    final state = ref.watch(musicAccessControllerProvider);
    final denied = state.step == MusicAccessStep.denied;

    final copy = <Widget>[
      ExcludeSemantics(
        child: Container(
          width: MusicAccessPage.badgeSize,
          height: MusicAccessPage.badgeSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.surface1, shape: BoxShape.circle),
          child: OffbeatIcon(
            OffbeatIcons.folderOpen,
            size: MusicAccessPage.badgeIconSize,
            color: c.text1,
          ),
        ),
      ),
      const SizedBox(height: MusicAccessPage.extraGap),
      Semantics(
        header: true,
        // Announced when the denied state replaces the reason.
        liveRegion: denied,
        child: Text(
          denied ? l10n.musicAccessDeniedTitle : l10n.musicAccessTitle,
          style: OffbeatType.displayL.copyWith(color: c.text1),
        ),
      ),
      Text(
        denied ? l10n.musicAccessDeniedBody : l10n.musicAccessBody,
        style: OffbeatType.bodyL.copyWith(
          fontWeight: FontWeight.w400,
          color: c.text2,
        ),
      ),
      if (!denied) ...[
        const SizedBox(height: MusicAccessPage.extraGap),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, point) in [
              l10n.musicAccessPointLibrary,
              l10n.musicAccessPointNewFiles,
              l10n.musicAccessPointSettings,
            ].indexed) ...[
              if (i > 0) const SizedBox(height: MusicAccessPage.pointGap),
              _Point(text: point),
            ],
          ],
        ),
      ],
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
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
                        MusicAccessPage.contentTop,
                        OffbeatSpacing.screenMargin,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, part) in copy.indexed) ...[
                            if (i > 0 && part is! SizedBox)
                              const SizedBox(
                                height: MusicAccessPage.contentGap,
                              ),
                            part,
                          ],
                        ],
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: OffbeatSpacing.s24),
                    switch (state.step) {
                      MusicAccessStep.scanning || MusicAccessStep.scanned =>
                        _ScanCard(state: state, onContinue: _goHome),
                      MusicAccessStep.failed => _ScanFailed(
                        onRetry: () => _controller.retry(),
                        onNotNow: _goHome,
                      ),
                      _ => _Actions(
                        state: state,
                        onAllow: () => _controller.allow(),
                        onOpenSettings: () => _controller.openSettings(),
                        onNotNow: _goHome,
                      ),
                    },
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line of the list under the reason: a check mark and the text.
class _Point extends StatelessWidget {
  const _Point({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: OffbeatIcon(
            OffbeatIcons.check,
            size: MusicAccessPage.checkSize,
            color: c.text1,
          ),
        ),
        const SizedBox(width: OffbeatSpacing.s12),
        Expanded(
          child: Text(text, style: OffbeatType.body.copyWith(color: c.text1)),
        ),
      ],
    );
  }
}

/// The bottom of S-03 for each step.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.state,
    required this.onAllow,
    required this.onOpenSettings,
    required this.onNotNow,
  });

  final MusicAccessState state;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (String primary, VoidCallback? onPrimary) = switch (state.step) {
      MusicAccessStep.denied => (l10n.musicAccessOpenSettings, onOpenSettings),
      MusicAccessStep.requesting => (l10n.musicAccessAllow, null),
      _ => (l10n.musicAccessAllow, onAllow),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        0,
        OffbeatSpacing.screenMargin,
        OffbeatSpacing.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OffbeatPillButton(
            label: primary,
            variant: OffbeatPillVariant.primary,
            onPressed: onPrimary,
          ),
          const SizedBox(height: MusicAccessPage.actionsGap),
          Center(
            child: OffbeatLinkButton(
              label: l10n.musicAccessNotNow,
              isLink: true,
              onPressed: onNotNow,
            ),
          ),
        ],
      ),
    );
  }
}

/// The scan card (artboards' second state): "Finding your music", the
/// progress, how many songs in how many albums so far, and "Continue",
/// which opens Home while the scan goes on. The bar is `text-1` on
/// `surface-3`: §2.2 does not list progress bars among the accent's places
/// (the artboard draws it in brass).
class _ScanCard extends ConsumerWidget {
  const _ScanCard({required this.state, required this.onContinue});

  final MusicAccessState state;
  final VoidCallback onContinue;

  /// Artboard geometry: margins, padding, gap, bar height, and the space
  /// above "Continue".
  static const EdgeInsets margin = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    0,
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s8,
  );
  static const double padding = 18;
  static const double gap = 12;
  static const double barHeight = 6;
  static const double continueGap = 4;

  /// How far the scan is: read / total, 1 when done, 0 while unknown.
  static double fractionOf(MusicAccessState state) {
    if (state.step == MusicAccessStep.scanned) return 1;
    final progress = state.progress;
    final total = progress?.total;
    if (progress == null || total == null || total <= 0) return 0;
    return (progress.read / total).clamp(0, 1).toDouble();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final counts =
        ref.watch(libraryCountsProvider).value ?? (songs: 0, albums: 0);
    final done = state.step == MusicAccessStep.scanned;
    final fraction = fractionOf(state);
    final percent = NumberFormat.percentPattern(
      Localizations.localeOf(context).toString(),
    ).format(fraction);
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: c.surface1,
        borderRadius: BorderRadius.circular(OffbeatRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.musicAccessScanTitle,
            style: OffbeatType.title.copyWith(color: c.text1),
          ),
          const SizedBox(height: gap),
          Semantics(
            label: l10n.musicAccessScanProgress,
            value: percent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(barHeight / 2),
              child: Container(
                height: barHeight,
                color: c.surface3,
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: OffbeatMotion.standard,
                  curve: OffbeatMotion.curve,
                  widthFactor: fraction,
                  heightFactor: 1,
                  child: ColoredBox(color: c.text1),
                ),
              ),
            ),
          ),
          const SizedBox(height: gap),
          Semantics(
            liveRegion: done,
            child: Text(
              done
                  ? l10n.musicAccessScanCount(counts.songs, counts.albums)
                  : l10n.musicAccessScanCountSoFar(counts.songs, counts.albums),
              style: OffbeatType.body
                  .copyWith(color: c.text2)
                  .withTabularFigures(),
            ),
          ),
          const SizedBox(height: gap + continueGap),
          OffbeatPillButton(
            label: l10n.musicAccessContinue,
            variant: OffbeatPillVariant.primary,
            isLink: true,
            onPressed: onContinue,
          ),
        ],
      ),
    );
  }
}

/// The first scan failed: what happened, "Try again" and "Not now" (the
/// app's general error copy).
class _ScanFailed extends StatelessWidget {
  const _ScanFailed({required this.onRetry, required this.onNotNow});

  final VoidCallback onRetry;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Container(
      margin: _ScanCard.margin,
      padding: const EdgeInsets.all(_ScanCard.padding),
      decoration: BoxDecoration(
        color: c.surface1,
        borderRadius: BorderRadius.circular(OffbeatRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            header: true,
            child: Text(
              l10n.errorStateTitle,
              style: OffbeatType.title.copyWith(color: c.text1),
            ),
          ),
          const SizedBox(height: _ScanCard.gap),
          Text(
            l10n.errorStateBody,
            style: OffbeatType.body.copyWith(color: c.text2),
          ),
          const SizedBox(height: _ScanCard.gap + _ScanCard.continueGap),
          OffbeatPillButton(
            label: l10n.errorStateRetry,
            variant: OffbeatPillVariant.primary,
            onPressed: onRetry,
          ),
          Center(
            child: OffbeatLinkButton(
              label: l10n.musicAccessNotNow,
              isLink: true,
              onPressed: onNotNow,
            ),
          ),
        ],
      ),
    );
  }
}
