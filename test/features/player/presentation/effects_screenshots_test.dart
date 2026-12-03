// WI-058 session 2: comparison renders of `B-S50-Equalizer` and
// `B-S51-PlaybackSettings` with the effect switches and Mono audio shown —
// the real views on the artboard's 390 × 844 phone with the artboard's
// values (S-50: Warm, on, for Studio Buds, Bass boost off, Wider stereo
// on; S-51: crossfade 6 s, gapless and normalise on, Mono audio off,
// Normal, both interruption switches on), the Low Tide accent, the bundled
// fonts and Studio's dock on the Studio tab. Written to
// docs/features/FEAT-004-studio-extras/screenshots/WI-058/ with
// --dart-define=WRITE_SCREENSHOTS=true (WI-041's and WI-043's renders stay
// in their own folders).
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/app/routes/route_table.dart';
import 'package:offbeat_music/design/components/controls/rows.dart';
import 'package:offbeat_music/features/player/domain/eq_band_mapping.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/player/domain/sound_effects.dart';
import 'package:offbeat_music/features/player/presentation/shared/equalizer_controller.dart';
import 'package:offbeat_music/features/player/presentation/studio/studio_equalizer_view.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:offbeat_music/features/settings/presentation/studio/studio_playback_settings_view.dart';
import 'package:offbeat_music/l10n/app_localizations_en.dart';

import '../../library/presentation/screenshot_support.dart';

const String _directory =
    'docs/features/FEAT-004-studio-extras/screenshots/WI-058';

void main() {
  setUpAll(loadScreenshotFonts);

  testWidgets('B-S50-Equalizer with the effect switches', (tester) async {
    final l10n = AppLocalizationsEn();
    final eq = EqSettings.preset(
      EqPreset.builtIns.firstWhere((preset) => preset.id == 'warm'),
      enabled: true,
    );
    final slots = equalizerSlots(eq, EqBandMapping.design);
    await captureArtboard(
      tester,
      'B-S50-Equalizer',
      AppMode.studio,
      StudioEqualizerView(
        values: EqualizerValues(
          enabled: true,
          presetId: 'warm',
          slots: slots,
          output: 'Studio Buds',
          outputIsSpeaker: false,
          summary: equalizerSummary(eq, slots, l10n),
          effects: const {
            SoundEffect.bassBoost: false,
            SoundEffect.widerStereo: true,
          },
        ),
        actions: EqualizerActions(
          onBack: () {},
          onEnabled: (_) {},
          onPreset: (_) {},
          onSlot: (_, _) {},
          onReset: () {},
          onOutput: () {},
          onEffect: (_, _) {},
        ),
      ),
      directory: _directory,
      tab: ShellTab.studio,
      check: () {
        expect(
          find.widgetWithText(OffbeatSwitchRow, 'Bass boost'),
          findsOneWidget,
        );
        expect(find.text('For headphones'), findsOneWidget);
        expect(find.text('Reset to flat'), findsOneWidget);
      },
    );
  });

  testWidgets('B-S51-PlaybackSettings with Mono audio', (tester) async {
    await captureArtboard(
      tester,
      'B-S51-PlaybackSettings',
      AppMode.studio,
      StudioPlaybackSettingsView(
        values: const PlaybackSettingsValues(
          crossfadeSeconds: 6,
          gapless: true,
          normaliseVolume: true,
          speed: 1,
          resumeAfterCall: true,
          pauseOnHeadphonesDisconnect: true,
          mono: false,
        ),
        actions: PlaybackSettingsActions(
          onBack: () {},
          onCrossfade: (_) {},
          onGapless: (_) {},
          onNormaliseVolume: (_) {},
          onSpeed: (_) {},
          onResumeAfterCall: (_) {},
          onPauseOnHeadphonesDisconnect: (_) {},
          onMono: () {},
        ),
      ),
      tab: ShellTab.studio,
      directory: _directory,
      check: () {
        expect(find.byType(PlaybackMonoRow), findsOneWidget);
        expect(find.text('Mono audio'), findsOneWidget);
      },
    );
  });
}
