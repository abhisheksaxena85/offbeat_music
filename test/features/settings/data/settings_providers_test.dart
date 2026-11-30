// Settings providers: defaults, set → stored and notified once (AC3 for the
// mode), restart through providers (AC2), refused writes, missing override.
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/settings/data/settings_providers.dart';
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';
import 'package:offbeat_music/features/settings/domain/fixed_accent.dart';
import 'package:offbeat_music/features/settings/domain/settings_repository.dart';
import 'package:offbeat_music/features/settings/domain/settings_values.dart';

import '../support.dart';

EqSettings _preset(String id, {bool enabled = true}) => EqSettings.preset(
  EqPreset.builtIns.firstWhere((preset) => preset.id == id),
  enabled: enabled,
);

ProviderContainer containerOn(SettingsRepository repository) =>
    ProviderContainer.test(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );

void main() {
  test('without the loaded store, reading a setting fails clearly', () {
    final container = ProviderContainer.test();

    expect(
      () => container.read(appModeSettingProvider),
      throwsA(
        predicate((Object e) => e.toString().contains('was not overridden')),
      ),
    );
  });

  test('providers start from the stored defaults', () async {
    final container = containerOn(await freshStore());

    expect(container.read(appModeSettingProvider), isNull);
    expect(container.read(firstRunCompleteSettingProvider), isFalse);
    expect(container.read(themeModeSettingProvider), ThemeMode.dark);
    expect(container.read(accentSourceSettingProvider), AccentSource.artwork);
    expect(container.read(trueBlackSettingProvider), isFalse);
    expect(container.read(reduceMotionSettingProvider), isFalse);
    expect(container.read(sleeveCornersSettingProvider), SleeveCorners.soft);
    expect(container.read(fixedAccentSettingProvider), FixedAccent.brass);
    expect(container.read(crossfadeEnabledSettingProvider), isTrue);
    expect(container.read(crossfadeSecondsSettingProvider), 6);
    expect(container.read(gaplessSettingProvider), isTrue);
    expect(container.read(normaliseVolumeSettingProvider), isFalse);
    expect(container.read(playbackSpeedSettingProvider), 1.0);
    expect(container.read(resumeAfterCallSettingProvider), isTrue);
    expect(container.read(pauseOnHeadphonesDisconnectSettingProvider), isTrue);
    expect(container.read(eqSettingProvider('speaker')), EqSettings.initial);
    expect(container.read(sleepTimerCustomMinutesSettingProvider), 25);
    expect(container.read(sleepTimerFadeOutSettingProvider), isTrue);
    expect(container.read(includedFoldersSettingProvider), isEmpty);
    expect(container.read(excludedFoldersSettingProvider), isEmpty);
  });

  test('providers start from values stored earlier', () async {
    final container = containerOn(
      await freshStore({
        SettingsKeys.appMode: 'studio',
        SettingsKeys.firstRunComplete: true,
        SettingsKeys.themeMode: 'light',
        SettingsKeys.accentSource: 'fixed',
        SettingsKeys.trueBlack: true,
        SettingsKeys.reduceMotion: true,
        SettingsKeys.sleeveCorners: 'round',
        SettingsKeys.fixedAccent: 'coral',
        SettingsKeys.crossfadeEnabled: false,
        SettingsKeys.crossfadeSeconds: 11,
        SettingsKeys.gapless: false,
        SettingsKeys.normaliseVolume: true,
        SettingsKeys.playbackSpeed: 0.75,
        SettingsKeys.resumeAfterCall: false,
        SettingsKeys.pauseOnHeadphonesDisconnect: false,
        SettingsKeys.eqByRoute:
            '{"speaker":{"enabled":true,"preset":"bright",'
            '"gains":[-1,-1,0,1,3,6,7]}}',
        SettingsKeys.sleepTimerCustomMinutes: 60,
        SettingsKeys.sleepTimerFadeOut: false,
        SettingsKeys.includedFolders: ['Music'],
        SettingsKeys.excludedFolders: ['Music/Demos'],
      }),
    );

    expect(container.read(appModeSettingProvider), AppMode.studio);
    expect(container.read(firstRunCompleteSettingProvider), isTrue);
    expect(container.read(themeModeSettingProvider), ThemeMode.light);
    expect(container.read(accentSourceSettingProvider), AccentSource.fixed);
    expect(container.read(trueBlackSettingProvider), isTrue);
    expect(container.read(reduceMotionSettingProvider), isTrue);
    expect(container.read(sleeveCornersSettingProvider), SleeveCorners.round);
    expect(container.read(fixedAccentSettingProvider), FixedAccent.coral);
    expect(container.read(crossfadeEnabledSettingProvider), isFalse);
    expect(container.read(crossfadeSecondsSettingProvider), 11);
    expect(container.read(gaplessSettingProvider), isFalse);
    expect(container.read(normaliseVolumeSettingProvider), isTrue);
    expect(container.read(playbackSpeedSettingProvider), 0.75);
    expect(container.read(resumeAfterCallSettingProvider), isFalse);
    expect(container.read(pauseOnHeadphonesDisconnectSettingProvider), isFalse);
    expect(container.read(eqSettingProvider('speaker')), _preset('bright'));
    expect(container.read(eqSettingProvider('wired')), EqSettings.initial);
    expect(container.read(sleepTimerCustomMinutesSettingProvider), 60);
    expect(container.read(sleepTimerFadeOutSettingProvider), isFalse);
    expect(container.read(includedFoldersSettingProvider), {'Music'});
    expect(container.read(excludedFoldersSettingProvider), {'Music/Demos'});
  });

  group('AC3 — changing the mode', () {
    late SharedPreferencesSettingsRepository repository;
    late ProviderContainer container;
    late List<(AppMode?, AppMode?)> heard;

    setUp(() async {
      repository = await freshStore();
      container = containerOn(repository);
      heard = [];
      container.listen<AppMode?>(
        appModeSettingProvider,
        (previous, next) => heard.add((previous, next)),
      );
    });

    test('notifies listeners once', () async {
      await container.read(appModeSettingProvider.notifier).set(AppMode.studio);

      expect(heard, [(null, AppMode.studio)]);
      expect(container.read(appModeSettingProvider), AppMode.studio);
    });

    test('notifies once per change, and not for the current mode', () async {
      final mode = container.read(appModeSettingProvider.notifier);

      await mode.set(AppMode.simple);
      await mode.set(AppMode.simple);
      await mode.set(AppMode.studio);
      await mode.set(AppMode.studio);
      await mode.set(AppMode.simple);

      expect(heard, [
        (null, AppMode.simple),
        (AppMode.simple, AppMode.studio),
        (AppMode.studio, AppMode.simple),
      ]);
    });

    test('listeners hear the change only after it is stored', () async {
      final storedWhenHeard = <AppMode?>[];
      container.listen<AppMode?>(
        appModeSettingProvider,
        (_, _) => storedWhenHeard.add(repository.appMode),
      );

      await container.read(appModeSettingProvider.notifier).set(AppMode.studio);

      expect(storedWhenHeard, [AppMode.studio]);
    });
  });

  test('each setting stores its new value and notifies once', () async {
    final repository = await freshStore();
    final container = containerOn(repository);
    var notifications = 0;
    void count(Object? _, Object? _) => notifications++;
    container
      ..listen(firstRunCompleteSettingProvider, count)
      ..listen(themeModeSettingProvider, count)
      ..listen(accentSourceSettingProvider, count)
      ..listen(trueBlackSettingProvider, count)
      ..listen(reduceMotionSettingProvider, count)
      ..listen(sleeveCornersSettingProvider, count)
      ..listen(fixedAccentSettingProvider, count)
      ..listen(crossfadeEnabledSettingProvider, count)
      ..listen(crossfadeSecondsSettingProvider, count)
      ..listen(gaplessSettingProvider, count)
      ..listen(normaliseVolumeSettingProvider, count)
      ..listen(playbackSpeedSettingProvider, count)
      ..listen(resumeAfterCallSettingProvider, count)
      ..listen(pauseOnHeadphonesDisconnectSettingProvider, count)
      ..listen(eqSettingProvider('speaker'), count)
      ..listen(sleepTimerCustomMinutesSettingProvider, count)
      ..listen(sleepTimerFadeOutSettingProvider, count)
      ..listen(includedFoldersSettingProvider, count)
      ..listen(excludedFoldersSettingProvider, count);

    await container.read(firstRunCompleteSettingProvider.notifier).set(true);
    await container
        .read(themeModeSettingProvider.notifier)
        .set(ThemeMode.system);
    await container
        .read(accentSourceSettingProvider.notifier)
        .set(AccentSource.fixed);
    await container.read(trueBlackSettingProvider.notifier).set(true);
    await container.read(reduceMotionSettingProvider.notifier).set(true);
    await container
        .read(sleeveCornersSettingProvider.notifier)
        .set(SleeveCorners.square);
    await container
        .read(fixedAccentSettingProvider.notifier)
        .set(FixedAccent.periwinkle);
    await container.read(crossfadeEnabledSettingProvider.notifier).set(false);
    await container.read(crossfadeSecondsSettingProvider.notifier).set(3);
    await container.read(gaplessSettingProvider.notifier).set(false);
    await container.read(normaliseVolumeSettingProvider.notifier).set(true);
    await container.read(playbackSpeedSettingProvider.notifier).set(1.5);
    await container.read(resumeAfterCallSettingProvider.notifier).set(false);
    await container
        .read(pauseOnHeadphonesDisconnectSettingProvider.notifier)
        .set(false);
    await container
        .read(eqSettingProvider('speaker').notifier)
        .set(_preset('vocal'));
    await container
        .read(sleepTimerCustomMinutesSettingProvider.notifier)
        .set(90);
    await container.read(sleepTimerFadeOutSettingProvider.notifier).set(false);
    await container.read(includedFoldersSettingProvider.notifier).set({
      'Music',
    });
    await container.read(excludedFoldersSettingProvider.notifier).set({
      'Music/Demos',
    });

    expect(notifications, 19);
    expect(container.read(firstRunCompleteSettingProvider), isTrue);
    expect(container.read(themeModeSettingProvider), ThemeMode.system);
    expect(container.read(accentSourceSettingProvider), AccentSource.fixed);
    expect(container.read(trueBlackSettingProvider), isTrue);
    expect(container.read(reduceMotionSettingProvider), isTrue);
    expect(container.read(sleeveCornersSettingProvider), SleeveCorners.square);

    expect(repository.firstRunComplete, isTrue);
    expect(repository.themeMode, ThemeMode.system);
    expect(repository.accentSource, AccentSource.fixed);
    expect(repository.trueBlack, isTrue);
    expect(repository.reduceMotion, isTrue);
    expect(repository.sleeveCorners, SleeveCorners.square);
    expect(repository.fixedAccent, FixedAccent.periwinkle);
    expect(repository.crossfadeEnabled, isFalse);
    expect(repository.crossfadeSeconds, 3);
    expect(repository.gapless, isFalse);
    expect(repository.normaliseVolume, isTrue);
    expect(repository.playbackSpeed, 1.5);
    expect(repository.resumeAfterCall, isFalse);
    expect(repository.pauseOnHeadphonesDisconnect, isFalse);
    expect(repository.eqFor('speaker'), _preset('vocal'));
    expect(repository.sleepTimerCustomMinutes, 90);
    expect(repository.sleepTimerFadeOut, isFalse);
    expect(repository.includedFolders, {'Music'});
    expect(repository.excludedFolders, {'Music/Demos'});
  });

  group('equalizer per route', () {
    test('each route has its own provider and state', () async {
      final container = containerOn(await freshStore());
      final speaker = <EqSettings>[];
      final buds = <EqSettings>[];
      container
        ..listen(eqSettingProvider('speaker'), (_, next) => speaker.add(next))
        ..listen(
          eqSettingProvider('bt:studio-buds'),
          (_, next) => buds.add(next),
        );

      await container
          .read(eqSettingProvider('bt:studio-buds').notifier)
          .set(_preset('warm'));

      expect(buds, [_preset('warm')]);
      expect(speaker, isEmpty);
      expect(container.read(eqSettingProvider('speaker')), EqSettings.initial);
    });

    test('an equal state set again notifies no one', () async {
      final container = containerOn(await freshStore());
      var notifications = 0;
      container.listen(eqSettingProvider('speaker'), (_, _) => notifications++);
      final notifier = container.read(eqSettingProvider('speaker').notifier);

      await notifier.set(_preset('warm'));
      await notifier.set(_preset('warm')); // a new, equal object

      expect(notifications, 1);
    });
  });

  group('folders', () {
    test('the state holds the stored, normalised paths', () async {
      final container = containerOn(await freshStore());

      await container.read(excludedFoldersSettingProvider.notifier).set({
        'Music/Demos/',
        r'Music\Voice memos',
      });

      expect(container.read(excludedFoldersSettingProvider), {
        'Music/Demos',
        'Music/Voice memos',
      });
    });

    test(
      'an equal set notifies no one; a different one notifies once',
      () async {
        final container = containerOn(await freshStore());
        var notifications = 0;
        container.listen(
          includedFoldersSettingProvider,
          (_, _) => notifications++,
        );
        final folders = container.read(includedFoldersSettingProvider.notifier);

        await folders.set({'Music', 'Podcasts'});
        await folders.set({'Podcasts', 'Music/'}); // same paths once normalised
        await folders.set({'Music'});

        expect(notifications, 2);
      },
    );
  });

  test('AC2 — values set through providers survive an app restart', () async {
    final before = containerOn(await freshStore());
    await before.read(appModeSettingProvider.notifier).set(AppMode.studio);
    await before.read(firstRunCompleteSettingProvider.notifier).set(true);
    await before.read(themeModeSettingProvider.notifier).set(ThemeMode.light);
    await before
        .read(accentSourceSettingProvider.notifier)
        .set(AccentSource.fixed);
    await before.read(trueBlackSettingProvider.notifier).set(true);
    await before.read(reduceMotionSettingProvider.notifier).set(true);
    await before
        .read(sleeveCornersSettingProvider.notifier)
        .set(SleeveCorners.round);
    await before
        .read(fixedAccentSettingProvider.notifier)
        .set(FixedAccent.mint);
    await before.read(crossfadeEnabledSettingProvider.notifier).set(false);
    await before.read(crossfadeSecondsSettingProvider.notifier).set(12);
    await before.read(gaplessSettingProvider.notifier).set(false);
    await before.read(normaliseVolumeSettingProvider.notifier).set(true);
    await before.read(playbackSpeedSettingProvider.notifier).set(2.0);
    await before.read(resumeAfterCallSettingProvider.notifier).set(false);
    await before
        .read(pauseOnHeadphonesDisconnectSettingProvider.notifier)
        .set(false);
    await before
        .read(eqSettingProvider('wired').notifier)
        .set(_preset('bass-boost'));
    await before.read(sleepTimerCustomMinutesSettingProvider.notifier).set(5);
    await before.read(sleepTimerFadeOutSettingProvider.notifier).set(false);
    await before.read(includedFoldersSettingProvider.notifier).set({'Music'});
    await before.read(excludedFoldersSettingProvider.notifier).set({
      'Music/Demos',
    });
    before.dispose();

    final after = containerOn(await restartApp());

    expect(after.read(appModeSettingProvider), AppMode.studio);
    expect(after.read(firstRunCompleteSettingProvider), isTrue);
    expect(after.read(themeModeSettingProvider), ThemeMode.light);
    expect(after.read(accentSourceSettingProvider), AccentSource.fixed);
    expect(after.read(trueBlackSettingProvider), isTrue);
    expect(after.read(reduceMotionSettingProvider), isTrue);
    expect(after.read(sleeveCornersSettingProvider), SleeveCorners.round);
    expect(after.read(fixedAccentSettingProvider), FixedAccent.mint);
    expect(after.read(crossfadeEnabledSettingProvider), isFalse);
    expect(after.read(crossfadeSecondsSettingProvider), 12);
    expect(after.read(gaplessSettingProvider), isFalse);
    expect(after.read(normaliseVolumeSettingProvider), isTrue);
    expect(after.read(playbackSpeedSettingProvider), 2.0);
    expect(after.read(resumeAfterCallSettingProvider), isFalse);
    expect(after.read(pauseOnHeadphonesDisconnectSettingProvider), isFalse);
    expect(after.read(eqSettingProvider('wired')), _preset('bass-boost'));
    expect(after.read(sleepTimerCustomMinutesSettingProvider), 5);
    expect(after.read(sleepTimerFadeOutSettingProvider), isFalse);
    expect(after.read(includedFoldersSettingProvider), {'Music'});
    expect(after.read(excludedFoldersSettingProvider), {'Music/Demos'});
  });

  test('a refused write keeps the old value and notifies no one', () async {
    final container = containerOn(
      SharedPreferencesSettingsRepository(
        RefusingPreferences({SettingsKeys.appMode: 'simple'}),
      ),
    );
    var notifications = 0;
    container.listen(appModeSettingProvider, (_, _) => notifications++);

    await expectLater(
      container.read(appModeSettingProvider.notifier).set(AppMode.studio),
      throwsA(isA<SettingsWriteException>()),
    );

    expect(container.read(appModeSettingProvider), AppMode.simple);
    expect(notifications, 0);
  });

  test(
    'a value out of range keeps the old value and notifies no one',
    () async {
      final container = containerOn(await freshStore());
      var notifications = 0;
      container.listen(
        crossfadeSecondsSettingProvider,
        (_, _) => notifications++,
      );

      await expectLater(
        container.read(crossfadeSecondsSettingProvider.notifier).set(0),
        throwsArgumentError,
      );

      expect(container.read(crossfadeSecondsSettingProvider), 6);
      expect(notifications, 0);
    },
  );
}
