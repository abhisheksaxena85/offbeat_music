// Spacing, radius, elevation and motion tokens against design-direction.md
// §4 and §6.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/design/tokens/elevation.dart';
import 'package:offbeat_music/design/tokens/motion.dart';
import 'package:offbeat_music/design/tokens/radii.dart';
import 'package:offbeat_music/design/tokens/spacing.dart';

import 'support.dart';

void main() {
  test('spacing: 4-point grid, margin 20, rows 60 / 52, targets 48', () {
    expect(OffbeatSpacing.steps, [4, 8, 12, 16, 20, 24, 32, 40, 56]);
    for (final step in OffbeatSpacing.steps) {
      expect(step % 4, 0);
    }
    expect(OffbeatSpacing.screenMargin, 20);
    expect(OffbeatSpacing.rowHeightSimple, 60);
    expect(OffbeatSpacing.rowHeightStudio, 52);
    expect(OffbeatSpacing.minTouchTarget, 48);
  });

  test('radius by role', () {
    expect(OffbeatRadii.sleeveSmall, 6);
    expect(OffbeatRadii.sleeveLarge, 10);
    expect(OffbeatRadii.card, 14);
    expect(OffbeatRadii.input, 16);
    expect(OffbeatRadii.sheet, 28);
    expect(OffbeatRadii.pill, isA<StadiumBorder>());
    expect(OffbeatRadii.circle, isA<CircleBorder>());
  });

  test('sleeves up to 64 px take 6, larger ones 10', () {
    expect(OffbeatRadii.sleeveFor(40), 6);
    expect(OffbeatRadii.sleeveFor(64), 6);
    expect(OffbeatRadii.sleeveFor(65), 10);
    expect(OffbeatRadii.sleeveFor(148), 10);
  });

  test('elevation: 24 blur, surface-2 at 78 %, shadow only on light', () {
    expect(OffbeatElevation.floatingBlurSigma, 24);
    expect(OffbeatElevation.floatingSurfaceOpacity, 0.78);
    expect(OffbeatElevation.floatingShadow(Brightness.dark), isEmpty);

    final shadow = OffbeatElevation.floatingShadow(Brightness.light).single;
    expect(shadow.offset, const Offset(0, 8));
    expect(shadow.blurRadius, 24);
    expect(hex(shadow.color), '#171411');
    expect(shadow.color.a, closeTo(0.12, 1 / 255));
  });

  test('motion: 120, 220, 360 and 600 ms; curve cubic-bezier(.2, 0, 0, 1)', () {
    expect(OffbeatMotion.micro, const Duration(milliseconds: 120));
    expect(OffbeatMotion.standard, const Duration(milliseconds: 220));
    expect(OffbeatMotion.emphasis, const Duration(milliseconds: 360));
    expect(OffbeatMotion.colour, const Duration(milliseconds: 600));

    const curve = OffbeatMotion.curve as Cubic;
    expect([curve.a, curve.b, curve.c, curve.d], [0.2, 0, 0, 1]);
  });
}
