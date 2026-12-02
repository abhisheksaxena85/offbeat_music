// WI-041: comparison renders of `B-S50-Equalizer`: the real view on the
// artboard's 390 × 844 phone with the artboard's sample values (Warm, on,
// for Studio Buds) on the designed seven bands, and the same on a 5-band
// device (Android's usual equalizer: 60, 230, 910, 3.6k, 14k Hz; ADR-006),
// the Low Tide accent, the bundled fonts and Studio's dock with the Studio
// tab selected. Written to docs/features/FEAT-002-flutter-app/screenshots/
// WI-041/ with --dart-define=WRITE_SCREENSHOTS=true.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/player/presentation/shared/equalizer_controller.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_equalizer_view.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-002-flutter-app/screenshots/WI-041';

StudioEqualizerView _view(EqBandMapping mapping) {
  final l10n = AppLocalizationsEn();
  final eq = EqSettings.preset(
    EqPreset.builtIns.firstWhere((preset) => preset.id == 'warm'),
    enabled: true,
  );
  final slots = equalizerSlots(eq, mapping);
  return StudioEqualizerView(
    values: EqualizerValues(
      enabled: true,
      presetId: 'warm',
      slots: slots,
      output: 'Studio Buds',
      outputIsSpeaker: false,
      summary: equalizerSummary(eq, slots, l10n),
    ),
    actions: EqualizerActions(
      onBack: () {},
      onEnabled: (_) {},
      onPreset: (_) {},
      onSlot: (_, _) {},
      onReset: () {},
      onOutput: () {},
    ),
  );
}

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S50-Equalizer', (tester) async {
    await captureArtboard(
      tester,
      'B-S50-Equalizer',
      AppMode.studio,
      _view(EqBandMapping.design),
      directory: _directory,
      tab: ShellTab.studio,
      check: () {
        expect(find.text('Saved for Studio Buds'), findsOneWidget);
        expect(find.text('Warm: up to +4 dB'), findsOneWidget);
        expect(find.text('Wider stereo'), findsNothing);
      },
    );
  });

  testWidgets('B-S50-Equalizer, 5-band device', (tester) async {
    await captureArtboard(
      tester,
      'B-S50-Equalizer-5band',
      AppMode.studio,
      _view(
        EqBandMapping(
          DeviceEqualizerInfo(
            bands: [
              for (final hz in [60, 230, 910, 3600, 14000])
                DeviceEqBand(hz * 1.0),
            ],
            minDb: -15,
            maxDb: 15,
          ),
        ),
      ),
      directory: _directory,
      tab: ShellTab.studio,
      check: () {
        expect(find.text('230'), findsOneWidget);
        expect(find.text('150'), findsNothing);
      },
    );
  });
}
