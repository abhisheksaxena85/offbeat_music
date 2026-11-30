// EqSettings: validation, the initial state (owner decision 2026-11-30:
// off, Flat), presets, value equality.
import 'package:flutter_test/flutter_test.dart';
import 'package:offbeat_music/features/player/domain/eq_preset.dart';
import 'package:offbeat_music/features/settings/domain/eq_settings.dart';

EqPreset _builtIn(String id) =>
    EqPreset.builtIns.firstWhere((preset) => preset.id == id);

void main() {
  test('a route starts off, on Flat', () {
    expect(EqSettings.initial.enabled, isFalse);
    expect(EqSettings.initial.presetId, 'flat');
    expect(EqSettings.initial.gainsDb, everyElement(0));
    expect(EqSettings.initial.gainsDb, hasLength(EqPreset.bandCount));
  });

  test('a preset brings its id and gains', () {
    final warm = EqSettings.preset(_builtIn('warm'), enabled: true);

    expect(warm.enabled, isTrue);
    expect(warm.presetId, 'warm');
    expect(warm.gainsDb, [4, 4, 2, 0, -1, 0, 2]);
  });

  test('a custom curve has no preset id', () {
    final custom = EqSettings(
      enabled: true,
      presetId: null,
      gainsDb: const [1, 2, 3, 4, 5, 6, 7],
    );

    expect(custom.presetId, isNull);
  });

  test('gains are copied and unmodifiable', () {
    final gains = <double>[0, 0, 0, 0, 0, 0, 0];
    final eq = EqSettings(enabled: true, presetId: null, gainsDb: gains);
    gains[0] = 5;

    expect(eq.gainsDb.first, 0);
    expect(() => eq.gainsDb[0] = 1, throwsUnsupportedError);
  });

  test('rejects a wrong band count, out-of-range gains, an empty id', () {
    EqSettings make({String? presetId = 'flat', List<double>? gains}) =>
        EqSettings(
          enabled: true,
          presetId: presetId,
          gainsDb: gains ?? const [0, 0, 0, 0, 0, 0, 0],
        );

    expect(() => make(gains: const [0, 0, 0]), throwsArgumentError);
    expect(
      () => make(gains: const [0, 0, 0, 12.5, 0, 0, 0]),
      throwsArgumentError,
    );
    expect(
      () => make(gains: const [0, 0, 0, double.nan, 0, 0, 0]),
      throwsArgumentError,
    );
    expect(() => make(presetId: ''), throwsArgumentError);
    expect(make(gains: const [-12, 12, 0, 0, 0, 0, 0]).gainsDb.first, -12);
  });

  test('equal by value', () {
    final a = EqSettings.preset(_builtIn('vocal'), enabled: true);
    final b = EqSettings(
      enabled: true,
      presetId: 'vocal',
      gainsDb: const [-2, -1, 1, 4, 4, 2, -1],
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(EqSettings.preset(_builtIn('vocal'), enabled: false)));
    expect(a, isNot(EqSettings.initial));
  });
}
