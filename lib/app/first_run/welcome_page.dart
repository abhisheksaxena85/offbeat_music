import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../design/components/controls/controls.dart';
import '../../design/components/music/music.dart';
import '../../design/components/sleeves/sample_sleeves.dart';
import '../../design/tokens/colors.dart';
import '../../design/tokens/spacing.dart';
import '../../design/tokens/typography.dart';
import '../../l10n/app_localizations.dart';
import '../routes.dart';

/// S-02 Welcome (artboard `A-S02-Welcome`; one version for both modes: the
/// Studio artboard's "I already have an account" link is left out, ADR-008).
///
/// A fan of three sample sleeves, the headline, one line and "Get started",
/// which opens the mode question (S-06). Back from Welcome leaves the app:
/// Launch replaces itself with Welcome.
///
/// The column is as tall as the screen and scrolls when the copy needs more
/// room (small screens, large text).
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  /// Artboard spacing: gap between the headline and the line, and the
  /// padding above and below the button.
  static const double copyGap = 14;
  static const EdgeInsets actionsPadding = EdgeInsets.fromLTRB(
    OffbeatSpacing.screenMargin,
    28,
    OffbeatSpacing.screenMargin,
    OffbeatSpacing.s8,
  );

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
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const WelcomeSleeveFan(),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: OffbeatSpacing.screenMargin,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                l10n.welcomeTitle,
                                style: OffbeatType.displayXl.copyWith(
                                  color: c.text1,
                                ),
                              ),
                            ),
                            const SizedBox(height: copyGap),
                            Text(
                              l10n.welcomeBody,
                              style: OffbeatType.bodyL.copyWith(
                                fontWeight: FontWeight.w400,
                                color: c.text2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: actionsPadding,
                        child: OffbeatPillButton(
                          label: l10n.welcomeGetStarted,
                          variant: OffbeatPillVariant.primary,
                          isLink: true,
                          onPressed: () => context.push(AppRoutes.chooseMode),
                        ),
                      ),
                    ],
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

/// Welcome's picture: three of the design's sample sleeves fanned out, the
/// middle one in front (`welcome()` in `design/gen/s_shared.js`).
/// Decorative (excluded from semantics). The middle sleeve stays centred on
/// any width; the outer two keep their inset from the edges.
class WelcomeSleeveFan extends StatelessWidget {
  const WelcomeSleeveFan({super.key});

  /// Geometry from the artboard: the picture's top margin and height, the
  /// outer sleeves' edge, inset, top and turn, and the middle sleeve's
  /// edge and top.
  static const double topMargin = 36;
  static const double height = 300;
  static const double outerEdge = 180;
  static const double outerInset = 28;
  static const double outerTop = 56;
  static const double leftTurnDegrees = -10;
  static const double rightTurnDegrees = 9;
  static const double middleEdge = 210;
  static const double middleTop = 24;

  /// The middle sleeve's shadow, `0 18px 40px rgba(0,0,0,.45)` on the
  /// artboard. Part of the picture, not a surface: §4's "no drop shadows on
  /// dark" is about the interface.
  static const BoxShadow middleShadow = BoxShadow(
    color: Color(0x73000000),
    offset: Offset(0, 18),
    blurRadius: 40,
  );

  /// The sleeves (ids in `SampleSleeve`): left, right, middle.
  static const String left = 'nightbus';
  static const String right = 'lanterns';
  static const String middle = 'lowtide';

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    Widget sleeve(String id, double edge) => OffbeatArtwork(
      image: SampleSleeve(id, pixels: (edge * dpr).ceil()),
      size: edge,
    );
    Widget turned(double degrees, Widget child) =>
        Transform.rotate(angle: degrees * math.pi / 180, child: child);

    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: topMargin),
        child: SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: outerInset,
                top: outerTop,
                child: turned(leftTurnDegrees, sleeve(left, outerEdge)),
              ),
              Positioned(
                right: outerInset,
                top: outerTop,
                child: turned(rightTurnDegrees, sleeve(right, outerEdge)),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: middleTop,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: OffbeatArtwork.borderRadiusFor(
                        middleEdge,
                        OffbeatArtworkShape.sleeve,
                      ),
                      boxShadow: const [middleShadow],
                    ),
                    child: sleeve(middle, middleEdge),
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
