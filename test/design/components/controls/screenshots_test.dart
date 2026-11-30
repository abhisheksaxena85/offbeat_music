// WI-017 comparison screenshots: each group of controls rendered with the
// bundled fonts (Bricolage Grotesque, Lucide) on the dark and light
// background, with the accent of the artboards' "playing" album (Low Tide
// Radio, fictional sample data).
//
// Always renders (and fails on layout errors). Writes the PNGs only when
// asked, so a normal `flutter test` leaves the working tree alone:
//
//   flutter test --dart-define=WRITE_SCREENSHOTS=true \
//     test/design/components/controls/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/accent/animated_accent.dart';
import 'package:offbeat_music/design/components/controls/controls.dart';
import 'package:offbeat_music/design/icons/offbeat_icons.dart';
import 'package:offbeat_music/design/theme/offbeat_theme.dart';
import 'package:offbeat_music/design/tokens/colors.dart';
import 'package:offbeat_music/design/tokens/typography.dart';

import 'buttons_test.dart' show lowTide;
import 'harness.dart';
import 'sheet.dart';

const _write = bool.fromEnvironment('WRITE_SCREENSHOTS');
const _outDir = 'docs/features/FEAT-002-flutter-app/screenshots/WI-017';

Future<void> _loadFonts() async {
  await (FontLoader(OffbeatType.fontFamily)..addFont(
        rootBundle.load('assets/fonts/BricolageGrotesque-Variable.ttf'),
      ))
      .load();
  await (FontLoader('packages/flutter_lucide/lucide')..addFont(
        rootBundle.load('packages/flutter_lucide/lib/fonts/lucide.ttf'),
      ))
      .load();
}

/// Pumps [child] at [width] logical px on the theme background and returns
/// its PNG (2× pixels).
Future<List<int>> _shoot(
  WidgetTester tester,
  Widget child, {
  required ThemeData theme,
  required double width,
  Future<void> Function()? before,
}) async {
  final key = GlobalKey();
  tester.view.physicalSize = Size(width, 1400) * tester.view.devicePixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    host(
      Builder(
        builder: (context) => Theme(
          data: themeWithAccent(Theme.of(context), lowTide),
          child: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: Builder(
                builder: (context) => ColoredBox(
                  color: Theme.of(context).extension<OffbeatColors>()!.bg,
                  child: SizedBox(
                    width: width,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      theme: theme,
    ),
  );
  await tester.pumpAndSettle();
  if (before != null) await before();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

void _save(String name, List<int> png) {
  if (!_write) return;
  Directory(_outDir).createSync(recursive: true);
  File('$_outDir/$name.png').writeAsBytesSync(png);
}

/// One row per control in its default, pressed, focused, disabled and
/// selected looks (AC3).
class _States extends StatelessWidget {
  const _States({required this.focus});

  final FocusNode focus;

  static const _labels = ['Default', 'Pressed', 'Focused', 'Disabled'];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<OffbeatColors>()!;
    Widget row(String name, Widget Function(int i) build) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              name,
              style: OffbeatType.micro.copyWith(color: t.text3),
            ),
          ),
          for (var i = 0; i < 4; i++)
            Expanded(
              child: Align(alignment: Alignment.centerLeft, child: build(i)),
            ),
        ],
      ),
    );
    VoidCallback? on(int i) => i == 3 ? null : () {};
    FocusNode? node(int i, int which) => i == 2 && which == 0 ? focus : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 112),
          child: Row(
            children: [
              for (final l in _labels)
                Expanded(
                  child: Text(
                    l,
                    style: OffbeatType.micro.copyWith(color: t.text3),
                  ),
                ),
            ],
          ),
        ),
        row(
          'Primary pill',
          (i) => OffbeatPillButton(
            key: ValueKey('primary$i'),
            label: 'Play',
            size: OffbeatPillSize.small,
            variant: OffbeatPillVariant.primary,
            focusNode: node(i, 0),
            onPressed: on(i),
          ),
        ),
        row(
          'Pill',
          (i) => OffbeatPillButton(
            key: ValueKey('pill$i'),
            label: 'Shuffle',
            size: OffbeatPillSize.small,
            onPressed: on(i),
          ),
        ),
        row(
          'Chip',
          (i) => OffbeatChip(
            key: ValueKey('chip$i'),
            label: 'Albums',
            selected: false,
            onPressed: on(i),
          ),
        ),
        row(
          'Chip, selected',
          (i) => OffbeatChip(
            key: ValueKey('chipOn$i'),
            label: 'Albums',
            selected: true,
            onPressed: on(i),
          ),
        ),
        row(
          'Icon button',
          (i) => OffbeatIconButton(
            key: ValueKey('icon$i'),
            icon: OffbeatIcons.ellipsis,
            semanticLabel: 'More',
            onPressed: on(i),
          ),
        ),
        row(
          'Liked',
          (i) => OffbeatIconButton(
            key: ValueKey('like$i'),
            icon: OffbeatIcons.heart,
            semanticLabel: 'Like',
            selected: true,
            selectedColor: ControlColors.of(context).accent,
            onPressed: on(i),
          ),
        ),
        row(
          'Link',
          (i) => OffbeatLinkButton(
            key: ValueKey('link$i'),
            label: 'See all',
            onPressed: on(i),
          ),
        ),
      ],
    );
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  final themes = {'dark': OffbeatTheme.dark, 'light': OffbeatTheme.light};

  for (final MapEntry(key: name, value: theme) in themes.entries) {
    testWidgets('Main (Foundations) buttons and chips, $name', (tester) async {
      final png = await _shoot(
        tester,
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: FoundationsButtons(),
        ),
        theme: theme,
        width: 460,
      );
      _save('Main-buttons-$name', png);
    });

    testWidgets('Settings controls (A-S60), $name', (tester) async {
      final png = await _shoot(
        tester,
        const SettingsControls(),
        theme: theme,
        width: 390,
      );
      _save('A-S60-Settings-controls-$name', png);
    });

    testWidgets('Other controls, $name', (tester) async {
      final png = await _shoot(
        tester,
        const OtherControls(),
        theme: theme,
        width: 390,
      );
      _save('controls-other-$name', png);
    });

    testWidgets('States (AC3), $name', (tester) async {
      useKeyboardFocusHighlights();
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final gestures = <TestGesture>[];
      final png = await _shoot(
        tester,
        _States(focus: focus),
        theme: theme,
        width: 700,
        before: () async {
          for (final key in [
            'primary1',
            'pill1',
            'chip1',
            'chipOn1',
            'icon1',
            'like1',
            'link1',
          ]) {
            gestures.add(
              await tester.startGesture(
                tester.getCenter(find.byKey(ValueKey(key))),
              ),
            );
            await tester.pump(const Duration(milliseconds: 200));
          }
          focus.requestFocus();
          await tester.pump(const Duration(milliseconds: 200));
        },
      );
      for (final g in gestures) {
        await g.up();
      }
      _save('controls-states-$name', png);
    });
  }
}
