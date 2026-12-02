// Settings store on shared_preferences: defaults (AC1), stored format,
// survival across a simulated restart (AC2), unreadable values, ranges,
// equalizer per route, folders, refused writes.
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/features/settings/domain/fixed_accent.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

EqSettings _preset(String id, {bool enabled = true}) => EqSettings.preset(
  EqPreset.builtIns.firstWhere((preset) => preset.id == id),
  enabled: enabled,
);

/// Sets every setting to a value other than its default.
Future<void> _changeEverything(SettingsRepository settings) async {
  await settings.setAppMode(AppMode.studio);
  await settings.setFirstRunComplete(true);
  await settings.setThemeMode(ThemeMode.light);
  await settings.setAccentSource(AccentSource.fixed);
  await settings.setFixedAccent(FixedAccent.mint);
  await settings.setTrueBlack(true);
  await settings.setReduceMotion(true);
  await settings.setSleeveCorners(SleeveCorners.square);
  await settings.setCrossfadeEnabled(false);
  await settings.setCrossfadeSeconds(9);
  await settings.setGapless(false);
  await settings.setNormaliseVolume(true);
  await settings.setPlaybackSpeed(1.25);
  await settings.setResumeAfterCall(false);
  await settings.setPauseOnHeadphonesDisconnect(false);
  await settings.setEqFor('bt:studio-buds', _preset('warm'));
  await settings.setSleepTimerCustomMinutes(40);
  await settings.setSleepTimerFadeOut(false);
  await settings.setIncludedFolders({'Music', 'Podcasts/Shows'});
  await settings.setExcludedFolders({'Music/Voice memos'});
}

void _expectEverythingChanged(SettingsRepository settings) {
  expect(settings.appMode, AppMode.studio);
  expect(settings.firstRunComplete, isTrue);
  expect(settings.themeMode, ThemeMode.light);
  expect(settings.accentSource, AccentSource.fixed);
  expect(settings.fixedAccent, FixedAccent.mint);
  expect(settings.trueBlack, isTrue);
  expect(settings.reduceMotion, isTrue);
  expect(settings.sleeveCorners, SleeveCorners.square);
  expect(settings.crossfadeEnabled, isFalse);
  expect(settings.crossfadeSeconds, 9);
  expect(settings.gapless, isFalse);
  expect(settings.normaliseVolume, isTrue);
  expect(settings.playbackSpeed, 1.25);
  expect(settings.resumeAfterCall, isFalse);
  expect(settings.pauseOnHeadphonesDisconnect, isFalse);
  expect(settings.eqFor('bt:studio-buds'), _preset('warm'));
  expect(settings.sleepTimerCustomMinutes, 40);
  expect(settings.sleepTimerFadeOut, isFalse);
  expect(settings.includedFolders, {'Music', 'Podcasts/Shows'});
  expect(settings.excludedFolders, {'Music/Voice memos'});
}

void main() {
  group('AC1 — a new install has the defaults drawn on the artboards', () {
    late SettingsRepository settings;

    setUp(() async => settings = await freshStore());

    test('mode and first run', () {
      expect(settings.appMode, isNull, reason: 'nothing is pre-selected');
      expect(settings.firstRunComplete, isFalse);
    });

    test('B-S61-Appearance (theme also A-S60-Settings)', () {
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.accentSource, AccentSource.artwork);
      expect(settings.fixedAccent, FixedAccent.brass);
      expect(settings.trueBlack, isFalse);
      expect(settings.reduceMotion, isFalse);
      expect(settings.sleeveCorners, SleeveCorners.soft);
    });

    test('A-S60-Settings and B-S51-PlaybackSettings', () {
      // The artboards draw it on; ADR-006 sets it off (WI-043).
      expect(settings.crossfadeEnabled, isFalse, reason: 'ADR-006: off');
      expect(settings.crossfadeSeconds, 6, reason: 'B-S51 "6 s"');
      expect(settings.gapless, isTrue, reason: 'on in both');
      expect(
        settings.normaliseVolume,
        isFalse,
        reason: 'A-S60 off, B-S51 on: owner decision 2026-11-30',
      );
      expect(settings.playbackSpeed, 1.0, reason: 'B-S51 "Normal"');
      expect(settings.resumeAfterCall, isTrue, reason: 'B-S51 on');
      expect(settings.pauseOnHeadphonesDisconnect, isTrue, reason: 'B-S51 on');
    });

    test('B-S50-Equalizer: off and Flat on every route (owner decision)', () {
      expect(settings.eqFor('speaker'), EqSettings.initial);
      expect(settings.eqFor('bt:studio-buds').enabled, isFalse);
      expect(settings.eqFor('bt:studio-buds').presetId, 'flat');
    });

    test('B-S36-SleepTimer', () {
      expect(settings.sleepTimerCustomMinutes, 25, reason: 'Custom 25 min');
      expect(settings.sleepTimerFadeOut, isTrue, reason: 'Fade out on');
    });

    test('folders: every folder on the phone, none left out', () {
      expect(settings.includedFolders, isEmpty);
      expect(settings.excludedFolders, isEmpty);
    });
  });

  test('defaults are the SettingsDefaults constants', () async {
    final settings = await freshStore();

    expect(settings.appMode, SettingsDefaults.appMode);
    expect(settings.firstRunComplete, SettingsDefaults.firstRunComplete);
    expect(settings.themeMode, SettingsDefaults.themeMode);
    expect(settings.accentSource, SettingsDefaults.accentSource);
    expect(settings.fixedAccent, SettingsDefaults.fixedAccent);
    expect(settings.trueBlack, SettingsDefaults.trueBlack);
    expect(settings.reduceMotion, SettingsDefaults.reduceMotion);
    expect(settings.sleeveCorners, SettingsDefaults.sleeveCorners);
    expect(settings.crossfadeEnabled, SettingsDefaults.crossfadeEnabled);
    expect(settings.crossfadeSeconds, SettingsDefaults.crossfadeSeconds);
    expect(settings.gapless, SettingsDefaults.gapless);
    expect(settings.normaliseVolume, SettingsDefaults.normaliseVolume);
    expect(settings.playbackSpeed, SettingsDefaults.playbackSpeed);
    expect(settings.resumeAfterCall, SettingsDefaults.resumeAfterCall);
    expect(
      settings.pauseOnHeadphonesDisconnect,
      SettingsDefaults.pauseOnHeadphonesDisconnect,
    );
    expect(
      settings.sleepTimerCustomMinutes,
      SettingsDefaults.sleepTimerCustomMinutes,
    );
    expect(settings.sleepTimerFadeOut, SettingsDefaults.sleepTimerFadeOut);
    expect(settings.includedFolders, SettingsDefaults.includedFolders);
    expect(settings.excludedFolders, SettingsDefaults.excludedFolders);
  });

  test('each setter changes what its getter returns', () async {
    final settings = await freshStore();

    await _changeEverything(settings);

    _expectEverythingChanged(settings);
  });

  test('values are stored under fixed keys in the documented form', () async {
    final settings = await freshStore();
    await _changeEverything(settings);

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(
      {for (final key in prefs.getKeys()) key: prefs.get(key)},
      {
        'settings.appMode': 'studio',
        'settings.firstRunComplete': true,
        'settings.themeMode': 'light',
        'settings.accentSource': 'fixed',
        'settings.fixedAccent': 'mint',
        'settings.trueBlack': true,
        'settings.reduceMotion': true,
        'settings.sleeveCorners': 'square',
        'settings.crossfadeEnabled': false,
        'settings.crossfadeSeconds': 9,
        'settings.gapless': false,
        'settings.normaliseVolume': true,
        'settings.playbackSpeed': 1.25,
        'settings.resumeAfterCall': false,
        'settings.pauseOnHeadphonesDisconnect': false,
        'settings.eqByRoute':
            '{"bt:studio-buds":{"enabled":true,"preset":"warm",'
            '"gains":[4.0,4.0,2.0,0.0,-1.0,0.0,2.0]}}',
        'settings.sleepTimerCustomMinutes': 40,
        'settings.sleepTimerFadeOut': false,
        'settings.includedFolders': ['Music', 'Podcasts/Shows'],
        'settings.excludedFolders': ['Music/Voice memos'],
      },
    );
  });

  group('AC2 — values survive an app restart', () {
    test('every setting changed from its default', () async {
      final before = await freshStore();
      await _changeEverything(before);

      final after = await restartApp();

      expect(after, isNot(same(before)));
      _expectEverythingChanged(after);
    });

    test('every value of every enum setting', () async {
      for (final mode in AppMode.values) {
        await (await freshStore()).setAppMode(mode);
        expect((await restartApp()).appMode, mode);
      }
      for (final mode in ThemeMode.values) {
        await (await freshStore()).setThemeMode(mode);
        expect((await restartApp()).themeMode, mode);
      }
      for (final source in AccentSource.values) {
        await (await freshStore()).setAccentSource(source);
        expect((await restartApp()).accentSource, source);
      }
      for (final accent in FixedAccent.values) {
        await (await freshStore()).setFixedAccent(accent);
        expect((await restartApp()).fixedAccent, accent);
      }
      for (final corners in SleeveCorners.values) {
        await (await freshStore()).setSleeveCorners(corners);
        expect((await restartApp()).sleeveCorners, corners);
      }
    });

    test('the ends of every range', () async {
      for (final seconds in [1, 12]) {
        await (await freshStore()).setCrossfadeSeconds(seconds);
        expect((await restartApp()).crossfadeSeconds, seconds);
      }
      for (final speed in [0.5, 0.75, 1.5, 2.0]) {
        await (await freshStore()).setPlaybackSpeed(speed);
        expect((await restartApp()).playbackSpeed, speed);
      }
      for (final minutes in [5, 240]) {
        await (await freshStore()).setSleepTimerCustomMinutes(minutes);
        expect((await restartApp()).sleepTimerCustomMinutes, minutes);
      }
    });

    test('flags switched against their default stay switched', () async {
      final before = await freshStore({
        SettingsKeys.firstRunComplete: true,
        SettingsKeys.trueBlack: true,
        SettingsKeys.reduceMotion: true,
        SettingsKeys.normaliseVolume: true,
      });
      await before.setFirstRunComplete(false);
      await before.setTrueBlack(false);
      await before.setReduceMotion(false);
      await before.setNormaliseVolume(false);
      await before.setCrossfadeEnabled(false);
      await before.setGapless(false);
      await before.setSleepTimerFadeOut(false);
      await before.setResumeAfterCall(false);
      await before.setPauseOnHeadphonesDisconnect(false);

      final after = await restartApp();

      expect(after.firstRunComplete, isFalse);
      expect(after.trueBlack, isFalse);
      expect(after.reduceMotion, isFalse);
      expect(after.normaliseVolume, isFalse);
      expect(after.crossfadeEnabled, isFalse);
      expect(after.gapless, isFalse);
      expect(after.sleepTimerFadeOut, isFalse);
      expect(after.resumeAfterCall, isFalse);
      expect(after.pauseOnHeadphonesDisconnect, isFalse);
    });

    test('equalizer of several routes, and a custom curve', () async {
      final before = await freshStore();
      final custom = EqSettings(
        enabled: true,
        presetId: null,
        gainsDb: const [1.5, -2, 0, 12, -12, 3.25, 0],
      );
      await before.setEqFor('speaker', _preset('bright', enabled: false));
      await before.setEqFor('bt:studio-buds', custom);
      await before.setEqFor('wired', _preset('vocal'));

      final after = await restartApp();

      expect(after.eqFor('speaker'), _preset('bright', enabled: false));
      expect(after.eqFor('bt:studio-buds'), custom);
      expect(after.eqFor('wired'), _preset('vocal'));
      expect(after.eqFor('car'), EqSettings.initial);
    });

    test('folder sets emptied again stay empty', () async {
      final before = await freshStore({
        SettingsKeys.includedFolders: ['Music'],
        SettingsKeys.excludedFolders: ['Music/Demos'],
      });
      await before.setIncludedFolders({});
      await before.setExcludedFolders({});

      final after = await restartApp();

      expect(after.includedFolders, isEmpty);
      expect(after.excludedFolders, isEmpty);
    });

    test('an unchanged install still reads the defaults', () async {
      await freshStore();

      final after = await restartApp();

      expect(after.appMode, isNull);
      expect(after.firstRunComplete, isFalse);
      expect(after.themeMode, ThemeMode.dark);
      expect(after.crossfadeSeconds, 6);
      expect(after.eqFor('speaker'), EqSettings.initial);
    });
  });

  group('equalizer per output route', () {
    test('setting one route leaves the others as they were', () async {
      final settings = await freshStore();
      await settings.setEqFor('speaker', _preset('vocal'));
      await settings.setEqFor('bt:studio-buds', _preset('warm'));
      await settings.setEqFor('speaker', _preset('vocal', enabled: false));

      expect(settings.eqFor('speaker'), _preset('vocal', enabled: false));
      expect(settings.eqFor('bt:studio-buds'), _preset('warm'));
    });

    test('route ids are taken as they are', () async {
      final settings = await freshStore();
      const odd = 'usb:"Desk DAC" {1}/ü';
      await settings.setEqFor(odd, _preset('bass-boost'));

      expect((await restartApp()).eqFor(odd), _preset('bass-boost'));
    });

    test('an empty route id is refused', () async {
      final settings = await freshStore();

      expect(() => settings.eqFor(''), throwsArgumentError);
      await expectLater(
        settings.setEqFor('', EqSettings.initial),
        throwsArgumentError,
      );
    });

    test('an unreadable entry reads as the initial state and is dropped '
        'on the next write; readable entries are kept', () async {
      final settings = await freshStore({
        SettingsKeys.eqByRoute:
            '{"speaker":{"enabled":true,"preset":"warm",'
            '"gains":[4,4,2,0,-1,0,2]},'
            '"short":{"enabled":true,"preset":"warm","gains":[1,2]},'
            '"loud":{"enabled":true,"preset":null,"gains":[0,0,0,40,0,0,0]},'
            '"text":{"enabled":"yes","preset":"warm","gains":[0,0,0,0,0,0,0]},'
            '"list":[1,2,3]}',
      });

      expect(settings.eqFor('speaker'), _preset('warm'));
      for (final route in ['short', 'loud', 'text', 'list']) {
        expect(settings.eqFor(route), EqSettings.initial, reason: route);
      }

      await settings.setEqFor('wired', _preset('vocal'));
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(SettingsKeys.eqByRoute),
        '{"speaker":{"enabled":true,"preset":"warm",'
        '"gains":[4,4,2,0,-1,0,2]},'
        '"wired":{"enabled":true,"preset":"vocal",'
        '"gains":[-2.0,-1.0,1.0,4.0,4.0,2.0,-1.0]}}',
      );
    });

    test('a stored value that is not a JSON object reads as initial, and '
        'the next write replaces it', () async {
      for (final Object raw in ['not json', '[1,2]', '"text"', 7]) {
        final settings = await freshStore({SettingsKeys.eqByRoute: raw});

        expect(settings.eqFor('speaker'), EqSettings.initial, reason: '$raw');

        await settings.setEqFor('speaker', _preset('warm'));
        expect(settings.eqFor('speaker'), _preset('warm'), reason: '$raw');
      }
    });
  });

  group('folders', () {
    test(
      'paths are stored normalised, sorted and without duplicates',
      () async {
        final settings = await freshStore();
        await settings.setIncludedFolders({
          'Music/',
          r'Music\Albums',
          ' Podcasts / Shows ',
          'Music',
        });

        expect(settings.includedFolders, {
          'Music',
          'Music/Albums',
          'Podcasts/Shows',
        });
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getStringList(SettingsKeys.includedFolders), [
          'Music',
          'Music/Albums',
          'Podcasts/Shows',
        ]);
      },
    );

    test('a path with no name is refused and nothing is written', () async {
      final settings = await freshStore({
        SettingsKeys.excludedFolders: ['Music/Demos'],
      });

      await expectLater(
        settings.setExcludedFolders({'Music/Voice memos', ' / '}),
        throwsArgumentError,
      );
      expect(settings.excludedFolders, {'Music/Demos'});
    });

    test('the returned set cannot be changed', () async {
      final settings = await freshStore({
        SettingsKeys.includedFolders: ['Music'],
      });

      expect(
        () => settings.includedFolders.add('Downloads'),
        throwsUnsupportedError,
      );
      expect(() => settings.excludedFolders.add('x'), throwsUnsupportedError);
    });
  });

  group('numbers out of range are refused before anything is written', () {
    late SharedPreferencesSettingsRepository settings;

    setUp(() async => settings = await freshStore());

    test('crossfade seconds: 1–12', () async {
      for (final seconds in [0, 13, -1]) {
        await expectLater(
          settings.setCrossfadeSeconds(seconds),
          throwsArgumentError,
          reason: '$seconds',
        );
      }
      expect(settings.crossfadeSeconds, 6);
    });

    test('speed: 0.5–2.0, finite', () async {
      for (final speed in [0.49, 2.01, 0.0, double.nan, double.infinity]) {
        await expectLater(
          settings.setPlaybackSpeed(speed),
          throwsArgumentError,
          reason: '$speed',
        );
      }
      expect(settings.playbackSpeed, 1.0);
    });

    test('sleep timer: 5–240 minutes in steps of 5', () async {
      for (final minutes in [0, 3, 26, 245, -5]) {
        await expectLater(
          settings.setSleepTimerCustomMinutes(minutes),
          throwsArgumentError,
          reason: '$minutes',
        );
      }
      expect(settings.sleepTimerCustomMinutes, 25);
    });

    test('nothing reached the device store', () async {
      await expectLater(settings.setCrossfadeSeconds(0), throwsArgumentError);
      await expectLater(settings.setPlaybackSpeed(3), throwsArgumentError);
      await expectLater(
        settings.setSleepTimerCustomMinutes(1),
        throwsArgumentError,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      expect(prefs.getKeys(), isEmpty);
    });
  });

  test('values that cannot be read back fall back to the defaults', () async {
    final settings = await freshStore({
      SettingsKeys.appMode: 'jazz', // unknown name
      SettingsKeys.firstRunComplete: 'true', // wrong type
      SettingsKeys.themeMode: 1, // wrong type
      SettingsKeys.accentSource: 'Artwork', // names are case-sensitive
      SettingsKeys.fixedAccent: 'gold',
      SettingsKeys.trueBlack: 1,
      SettingsKeys.reduceMotion: <String>['yes'],
      SettingsKeys.sleeveCorners: '',
      SettingsKeys.crossfadeEnabled: 'on',
      SettingsKeys.crossfadeSeconds: 30, // out of range
      SettingsKeys.gapless: 0,
      SettingsKeys.normaliseVolume: 'true',
      SettingsKeys.playbackSpeed: 4.0, // out of range
      SettingsKeys.resumeAfterCall: 'yes',
      SettingsKeys.pauseOnHeadphonesDisconnect: 0,
      SettingsKeys.sleepTimerCustomMinutes: 27, // not a step of 5
      SettingsKeys.sleepTimerFadeOut: 'no',
      SettingsKeys.includedFolders: 'Music', // not a list
      SettingsKeys.excludedFolders: <String>['Music', ''], // empty path
    });

    expect(settings.appMode, isNull);
    expect(settings.firstRunComplete, isFalse);
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.accentSource, AccentSource.artwork);
    expect(settings.fixedAccent, FixedAccent.brass);
    expect(settings.trueBlack, isFalse);
    expect(settings.reduceMotion, isFalse);
    expect(settings.sleeveCorners, SleeveCorners.soft);
    expect(settings.crossfadeEnabled, isFalse);
    expect(settings.crossfadeSeconds, 6);
    expect(settings.gapless, isTrue);
    expect(settings.normaliseVolume, isFalse);
    expect(settings.playbackSpeed, 1.0);
    expect(settings.resumeAfterCall, isTrue);
    expect(settings.pauseOnHeadphonesDisconnect, isTrue);
    expect(settings.sleepTimerCustomMinutes, 25);
    expect(settings.sleepTimerFadeOut, isTrue);
    expect(settings.includedFolders, isEmpty);
    expect(settings.excludedFolders, isEmpty);
  });

  test('numbers of the other kind fall back to the defaults', () async {
    final settings = await freshStore({
      SettingsKeys.crossfadeSeconds: 6.0, // a double, not an int
      SettingsKeys.playbackSpeed: 1, // an int, not a double
      SettingsKeys.sleepTimerCustomMinutes: '30',
    });

    expect(settings.crossfadeSeconds, 6);
    expect(settings.playbackSpeed, 1.0);
    expect(settings.sleepTimerCustomMinutes, 25);
  });

  group('a write the platform refuses', () {
    late SharedPreferencesSettingsRepository settings;

    setUp(() {
      settings = SharedPreferencesSettingsRepository(
        RefusingPreferences({
          SettingsKeys.appMode: 'simple',
          SettingsKeys.trueBlack: true,
          SettingsKeys.crossfadeSeconds: 4,
          SettingsKeys.playbackSpeed: 1.5,
          SettingsKeys.excludedFolders: ['Music/Demos'],
        }),
      );
    });

    test('throws SettingsWriteException naming the key', () async {
      await expectLater(
        settings.setAppMode(AppMode.studio),
        throwsA(
          isA<SettingsWriteException>().having(
            (e) => e.key,
            'key',
            SettingsKeys.appMode,
          ),
        ),
      );
      final writes = <(String, Future<void> Function())>[
        (SettingsKeys.trueBlack, () => settings.setTrueBlack(false)),
        (SettingsKeys.crossfadeSeconds, () => settings.setCrossfadeSeconds(8)),
        (SettingsKeys.playbackSpeed, () => settings.setPlaybackSpeed(0.75)),
        (
          SettingsKeys.eqByRoute,
          () => settings.setEqFor('speaker', _preset('warm')),
        ),
        (
          SettingsKeys.excludedFolders,
          () => settings.setExcludedFolders({'Music'}),
        ),
      ];
      for (final (key, write) in writes) {
        await expectLater(
          write(),
          throwsA(
            isA<SettingsWriteException>().having((e) => e.key, 'key', key),
          ),
        );
      }
    });

    test('leaves the getters on the stored value', () async {
      Future<void> refused(Future<void> write) =>
          expectLater(write, throwsA(isA<SettingsWriteException>()));

      await refused(settings.setAppMode(AppMode.studio));
      await refused(settings.setSleeveCorners(SleeveCorners.round));
      await refused(settings.setCrossfadeSeconds(8));
      await refused(settings.setPlaybackSpeed(0.75));
      await refused(settings.setEqFor('speaker', _preset('warm')));
      await refused(settings.setExcludedFolders({'Music'}));

      expect(settings.appMode, AppMode.simple);
      expect(settings.sleeveCorners, SleeveCorners.soft);
      expect(settings.crossfadeSeconds, 4);
      expect(settings.playbackSpeed, 1.5);
      expect(settings.eqFor('speaker'), EqSettings.initial);
      expect(settings.excludedFolders, {'Music/Demos'});
    });
  });
}
