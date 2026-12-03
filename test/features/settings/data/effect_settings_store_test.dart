// WI-058 session 1: Bass boost and Wider stereo are stored per output route
// beside the equalizer (`settings.effectsByRoute`), survive a restart, and
// unreadable entries read as both off.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/sound_effects.dart';
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/effect_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EffectSettings', () {
    test('both off at first', () {
      expect(EffectSettings.initial.on, isEmpty);
      expect(EffectSettings.initial, const EffectSettings());
    });

    test('switches one effect, keeping the other', () {
      const both = EffectSettings(bassBoost: true, widerStereo: true);
      final wideOnly = both.withEffect(SoundEffect.bassBoost, enabled: false);
      expect(wideOnly, const EffectSettings(widerStereo: true));
      expect(wideOnly.isOn(SoundEffect.widerStereo), isTrue);
      expect(wideOnly.withEffect(SoundEffect.bassBoost, enabled: true), both);
      expect(EffectSettings.of({SoundEffect.bassBoost}).on, {
        SoundEffect.bassBoost,
      });
    });
  });

  test('a route never set has both off', () async {
    final settings = await freshStore();
    expect(settings.effectsFor('speaker'), EffectSettings.initial);
    expect(() => settings.effectsFor(''), throwsArgumentError);
    expect(
      () => settings.setEffectsFor('', EffectSettings.initial),
      throwsArgumentError,
    );
  });

  test('each route keeps its own, after a restart too', () async {
    final settings = await freshStore();
    await settings.setEffectsFor(
      'speaker',
      const EffectSettings(widerStereo: true),
    );
    await settings.setEffectsFor(
      'bt:studio-buds',
      const EffectSettings(bassBoost: true, widerStereo: true),
    );
    await settings.setEffectsFor('speaker', const EffectSettings());

    final after = await restartApp();
    expect(after.effectsFor('speaker'), const EffectSettings());
    expect(
      after.effectsFor('bt:studio-buds'),
      const EffectSettings(bassBoost: true, widerStereo: true),
    );
    expect(after.effectsFor('wired'), EffectSettings.initial);
  });

  test('stored as one JSON object under a fixed key, apart from the '
      'equalizer', () async {
    final settings = await freshStore();
    await settings.setEffectsFor(
      'speaker',
      const EffectSettings(bassBoost: true),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString(SettingsKeys.effectsByRoute)!), {
      'speaker': {'bassBoost': true, 'widerStereo': false},
    });
    expect(prefs.containsKey(SettingsKeys.eqByRoute), isFalse);
  });

  test('unreadable entries read as both off and are dropped on the next '
      'write', () async {
    final settings = await freshStore({
      SettingsKeys.effectsByRoute: jsonEncode({
        'speaker': {'bassBoost': 'yes', 'widerStereo': true},
        'wired': {'bassBoost': true, 'widerStereo': false},
      }),
    });
    expect(settings.effectsFor('speaker'), EffectSettings.initial);
    expect(settings.effectsFor('wired'), const EffectSettings(bassBoost: true));
    await settings.setEffectsFor(
      'car',
      const EffectSettings(widerStereo: true),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(
      (jsonDecode(prefs.getString(SettingsKeys.effectsByRoute)!) as Map).keys,
      unorderedEquals(['wired', 'car']),
    );

    final broken = await freshStore({SettingsKeys.effectsByRoute: '{not json'});
    expect(broken.effectsFor('speaker'), EffectSettings.initial);
  });
}
