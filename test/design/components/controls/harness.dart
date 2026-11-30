import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/l10n/app_localizations.dart';

/// Screen sizes every control is laid out at (WI-017 verification).
const List<Size> screenSizes = [Size(360, 640), Size(430, 932)];

/// Text scales every control is laid out at.
const List<double> textScales = [1.0, 2.0];

/// Wraps [child] in the app's localisation, [theme] and a [size] screen
/// with [textScale], on the theme background.
Widget host(
  Widget child, {
  required ThemeData theme,
  double textScale = 1.0,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: theme,
    debugShowCheckedModeBanner: false,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: app!,
    ),
    home: Scaffold(body: child),
  );
}

/// Pumps [child] on a [size] screen (390 × 844 by default).
Future<void> pumpControl(
  WidgetTester tester,
  Widget child, {
  required ThemeData theme,
  Size size = const Size(390, 844),
  double textScale = 1.0,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    host(
      child,
      theme: theme,
      textScale: textScale,
      disableAnimations: disableAnimations,
    ),
  );
}

/// The tokens of the theme around [finder].
OffbeatColors tokensAt(WidgetTester tester, Finder finder) =>
    Theme.of(tester.element(finder)).extension<OffbeatColors>()!;

/// The hit box of the control [of] (its [OffbeatPressable]).
Finder hitBoxOf(Finder of) =>
    find.descendant(of: of, matching: find.byType(OffbeatPressable)).first;

/// The colour of the first [ShapeDecoration] or [BoxDecoration] (or plain
/// colour) set on an [AnimatedContainer] below [of], in tree order.
Color? fillOf(WidgetTester tester, Finder of) {
  final container = tester.widget<AnimatedContainer>(
    find.descendant(of: of, matching: find.byType(AnimatedContainer)).first,
  );
  return decorationColor(container.decoration);
}

Color? decorationColor(Decoration? d) => switch (d) {
  ShapeDecoration(:final color) => color,
  BoxDecoration(:final color) => color,
  _ => null,
};

/// Whether the focus ring of the control [of] is showing.
bool focusRingVisible(WidgetTester tester, Finder of) => tester
    .widget<FocusRing>(
      find.descendant(of: of, matching: find.byType(FocusRing)),
    )
    .visible;

/// Makes focus highlights show, as with a keyboard, for this test.
void useKeyboardFocusHighlights() {
  FocusManager.instance.highlightStrategy =
      FocusHighlightStrategy.alwaysTraditional;
  addTearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );
}

/// Whether the control [of] is drawn dimmed as disabled.
bool isDimmed(WidgetTester tester, Finder of) => tester
    .widgetList<Opacity>(
      find.descendant(of: of, matching: find.byType(Opacity)),
    )
    .any((o) => o.opacity == ControlColors.disabledOpacity);

/// Presses Enter while [node] has focus.
Future<void> activateWithKeyboard(WidgetTester tester, FocusNode node) async {
  node.requestFocus();
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pump();
}
