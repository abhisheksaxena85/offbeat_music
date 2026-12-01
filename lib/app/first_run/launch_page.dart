import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/components/controls/controls.dart';
import '../../design/components/music/music.dart';
import '../../design/theme/offbeat_theme.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/typography.dart';
import '../../features/settings/data/settings_providers.dart';
import '../../features/settings/domain/settings_values.dart';
import '../../l10n/app_localizations.dart';
import '../routes.dart';
import '../startup/app_startup.dart';

/// Where the app goes from Launch: Welcome until first run is finished
/// (closing the app before answering the mode question shows it again,
/// from Welcome), then the chosen mode's Home.
String launchDestination({
  required bool firstRunComplete,
  required AppMode? mode,
}) => switch ((firstRunComplete, mode)) {
  (true, AppMode.simple) => AppRoutes.simpleHome,
  (true, AppMode.studio) => AppRoutes.studioHome,
  _ => AppRoutes.welcome,
};

/// S-01 Launch (artboards `A-S01-Launch`, `B-S01-Launch`): the mark and the
/// name on the glow, shown from the first frame while start-up opens the
/// database, the settings store and the audio service
/// ([appReadyProvider]); then it moves on by itself ([launchDestination]).
///
/// Always dark, like the native splash before it: the stored theme is not
/// known until the settings store is loaded. If start-up fails it shows the
/// error block with "Try again".
class LaunchPage extends ConsumerStatefulWidget {
  const LaunchPage({super.key});

  @override
  ConsumerState<LaunchPage> createState() => _LaunchPageState();
}

class _LaunchPageState extends ConsumerState<LaunchPage> {
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(appReadyProvider, (_, next) {
      if (next is AsyncData<void>) _leave();
    }, fireImmediately: true);
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    // Navigate after this frame: the listener may fire during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.go(
        launchDestination(
          firstRunComplete: ref.read(firstRunCompleteSettingProvider),
          mode: ref.read(appModeSettingProvider),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final failed = ref.watch(appReadyProvider.select((s) => s.hasError));
    return Theme(
      data: OffbeatTheme.dark,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          body: OffbeatGlow(
            child: SafeArea(
              child: failed
                  ? _StartFailed(
                      onRetry: () => ref.invalidate(appServicesProvider),
                    )
                  : const Center(child: LaunchBrand()),
            ),
          ),
        ),
      ),
    );
  }
}

/// The mark above the name, as on S-01.
class LaunchBrand extends StatelessWidget {
  const LaunchBrand({super.key});

  /// Space between the mark and the name (artboard: 28).
  static const double gap = 28;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const OffbeatMark(),
        const SizedBox(height: gap),
        Text(
          AppLocalizations.of(context).launchLabel,
          style: OffbeatType.displayXl.copyWith(color: c.text1),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// The Offbeat mark: a sleeve (a rounded square in `text-1`) in front of a
/// record (a circle in brass) that slides out to its right. Decorative
/// (excluded from semantics). The native splash draws the same mark
/// (`android/app/src/main/res/drawable/splash_mark.xml`).
class OffbeatMark extends StatelessWidget {
  const OffbeatMark({super.key});

  /// The mark's box, the sleeve's and record's edge, how far the record
  /// sits to the right, and the sleeve's corner (artboard `A-S01-Launch`;
  /// brand geometry, not a radius token).
  static const Size size = Size(140, 92);
  static const double edge = 92;
  static const double recordOffset = 48;
  static const double sleeveCorner = 12;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          children: [
            Positioned(
              left: recordOffset,
              top: 0,
              width: edge,
              height: edge,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.brass,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              width: edge,
              height: edge,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.text1,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(sleeveCorner),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StartFailed extends StatelessWidget {
  const _StartFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: OffbeatEmptyState.error(
        title: l10n.errorStateTitle,
        body: l10n.errorStateBody,
        actions: [
          OffbeatPillButton(
            label: l10n.errorStateRetry,
            variant: OffbeatPillVariant.primary,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
