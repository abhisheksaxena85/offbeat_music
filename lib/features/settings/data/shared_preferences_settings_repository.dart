import 'dart:convert';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../../library/domain/folder.dart';
import '../../library/domain/library_sort.dart';
import '../domain/effect_settings.dart';
import '../domain/eq_settings.dart';
import '../domain/fixed_accent.dart';
import '../domain/settings_repository.dart';
import '../domain/settings_values.dart';

/// Storage keys. Part of the stored format: never rename one.
abstract final class SettingsKeys {
  static const String appMode = 'settings.appMode';
  static const String firstRunComplete = 'settings.firstRunComplete';
  static const String themeMode = 'settings.themeMode';
  static const String accentSource = 'settings.accentSource';
  static const String fixedAccent = 'settings.fixedAccent';
  static const String trueBlack = 'settings.trueBlack';
  static const String reduceMotion = 'settings.reduceMotion';
  static const String sleeveCorners = 'settings.sleeveCorners';
  static const String crossfadeEnabled = 'settings.crossfadeEnabled';
  static const String crossfadeSeconds = 'settings.crossfadeSeconds';
  static const String gapless = 'settings.gapless';
  static const String normaliseVolume = 'settings.normaliseVolume';
  static const String playbackSpeed = 'settings.playbackSpeed';
  static const String resumeAfterCall = 'settings.resumeAfterCall';
  static const String pauseOnHeadphonesDisconnect =
      'settings.pauseOnHeadphonesDisconnect';

  /// One JSON object for every route:
  /// `{"<route id>": {"enabled": bool, "preset": String|null, "gains": [7 numbers]}}`.
  static const String eqByRoute = 'settings.eqByRoute';

  /// One JSON object for every route (WI-058):
  /// `{"<route id>": {"bassBoost": bool, "widerStereo": bool}}`.
  static const String effectsByRoute = 'settings.effectsByRoute';
  static const String sleepTimerCustomMinutes =
      'settings.sleepTimerCustomMinutes';
  static const String sleepTimerFadeOut = 'settings.sleepTimerFadeOut';
  static const String includedFolders = 'settings.includedFolders';
  static const String excludedFolders = 'settings.excludedFolders';

  /// ISO 8601 UTC text (WI-039).
  static const String lastScanAt = 'settings.lastScanAt';

  /// The Library's choices, one key each per mode (WI-040):
  /// `settings.libraryList.simple`, `settings.libraryList.studio`, ….
  static String libraryList(AppMode mode) =>
      'settings.libraryList.${mode.name}';

  /// One JSON object per mode: `{"<list name>": "<sort name>"}`.
  static String librarySorts(AppMode mode) =>
      'settings.librarySorts.${mode.name}';
  static String libraryLayout(AppMode mode) =>
      'settings.libraryLayout.${mode.name}';
}

/// [SettingsRepository] on `shared_preferences` (ADR-004).
///
/// Enums are stored by `name`, flags as `bool`, whole numbers as `int`,
/// speed as `double`, folders as sorted string lists and the equalizer as
/// one JSON string. Reads come from the plugin's in-memory cache, which
/// [load] fills once at start-up.
final class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._prefs);

  /// Reads the stored settings from the device.
  static Future<SharedPreferencesSettingsRepository> load() async =>
      SharedPreferencesSettingsRepository(
        await SharedPreferences.getInstance(),
      );

  final SharedPreferences _prefs;

  @override
  AppMode? get appMode => _readEnum(SettingsKeys.appMode, AppMode.values);

  @override
  Future<void> setAppMode(AppMode mode) =>
      _writeString(SettingsKeys.appMode, mode.name);

  @override
  bool get firstRunComplete => _readBool(
    SettingsKeys.firstRunComplete,
    SettingsDefaults.firstRunComplete,
  );

  @override
  Future<void> setFirstRunComplete(bool complete) =>
      _writeBool(SettingsKeys.firstRunComplete, complete);

  @override
  ThemeMode get themeMode =>
      _readEnum(SettingsKeys.themeMode, ThemeMode.values) ??
      SettingsDefaults.themeMode;

  @override
  Future<void> setThemeMode(ThemeMode mode) =>
      _writeString(SettingsKeys.themeMode, mode.name);

  @override
  AccentSource get accentSource =>
      _readEnum(SettingsKeys.accentSource, AccentSource.values) ??
      SettingsDefaults.accentSource;

  @override
  Future<void> setAccentSource(AccentSource source) =>
      _writeString(SettingsKeys.accentSource, source.name);

  @override
  FixedAccent get fixedAccent =>
      _readEnum(SettingsKeys.fixedAccent, FixedAccent.values) ??
      SettingsDefaults.fixedAccent;

  @override
  Future<void> setFixedAccent(FixedAccent accent) =>
      _writeString(SettingsKeys.fixedAccent, accent.name);

  @override
  bool get trueBlack =>
      _readBool(SettingsKeys.trueBlack, SettingsDefaults.trueBlack);

  @override
  Future<void> setTrueBlack(bool enabled) =>
      _writeBool(SettingsKeys.trueBlack, enabled);

  @override
  bool get reduceMotion =>
      _readBool(SettingsKeys.reduceMotion, SettingsDefaults.reduceMotion);

  @override
  Future<void> setReduceMotion(bool enabled) =>
      _writeBool(SettingsKeys.reduceMotion, enabled);

  @override
  SleeveCorners get sleeveCorners =>
      _readEnum(SettingsKeys.sleeveCorners, SleeveCorners.values) ??
      SettingsDefaults.sleeveCorners;

  @override
  Future<void> setSleeveCorners(SleeveCorners corners) =>
      _writeString(SettingsKeys.sleeveCorners, corners.name);

  @override
  bool get crossfadeEnabled => _readBool(
    SettingsKeys.crossfadeEnabled,
    SettingsDefaults.crossfadeEnabled,
  );

  @override
  Future<void> setCrossfadeEnabled(bool enabled) =>
      _writeBool(SettingsKeys.crossfadeEnabled, enabled);

  @override
  int get crossfadeSeconds {
    final raw = _prefs.get(SettingsKeys.crossfadeSeconds);
    return raw is int && _crossfadeInRange(raw)
        ? raw
        : SettingsDefaults.crossfadeSeconds;
  }

  @override
  Future<void> setCrossfadeSeconds(int seconds) async {
    if (!_crossfadeInRange(seconds)) {
      throw RangeError.range(
        seconds,
        SettingsLimits.crossfadeMinSeconds,
        SettingsLimits.crossfadeMaxSeconds,
        'seconds',
      );
    }
    return _writeInt(SettingsKeys.crossfadeSeconds, seconds);
  }

  @override
  bool get gapless => _readBool(SettingsKeys.gapless, SettingsDefaults.gapless);

  @override
  Future<void> setGapless(bool enabled) =>
      _writeBool(SettingsKeys.gapless, enabled);

  @override
  bool get normaliseVolume =>
      _readBool(SettingsKeys.normaliseVolume, SettingsDefaults.normaliseVolume);

  @override
  Future<void> setNormaliseVolume(bool enabled) =>
      _writeBool(SettingsKeys.normaliseVolume, enabled);

  @override
  double get playbackSpeed {
    final raw = _prefs.get(SettingsKeys.playbackSpeed);
    return raw is double && _speedInRange(raw)
        ? raw
        : SettingsDefaults.playbackSpeed;
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    if (!_speedInRange(speed)) {
      throw ArgumentError.value(
        speed,
        'speed',
        'Must be within ${SettingsLimits.minSpeed}–${SettingsLimits.maxSpeed}',
      );
    }
    return _writeDouble(SettingsKeys.playbackSpeed, speed);
  }

  @override
  bool get resumeAfterCall =>
      _readBool(SettingsKeys.resumeAfterCall, SettingsDefaults.resumeAfterCall);

  @override
  Future<void> setResumeAfterCall(bool enabled) =>
      _writeBool(SettingsKeys.resumeAfterCall, enabled);

  @override
  bool get pauseOnHeadphonesDisconnect => _readBool(
    SettingsKeys.pauseOnHeadphonesDisconnect,
    SettingsDefaults.pauseOnHeadphonesDisconnect,
  );

  @override
  Future<void> setPauseOnHeadphonesDisconnect(bool enabled) =>
      _writeBool(SettingsKeys.pauseOnHeadphonesDisconnect, enabled);

  @override
  EqSettings eqFor(String routeId) {
    _checkRouteId(routeId);
    final entry = _readEqMap()[routeId];
    return entry == null ? EqSettings.initial : _eqFromJson(entry);
  }

  @override
  Future<void> setEqFor(String routeId, EqSettings eq) async {
    _checkRouteId(routeId);
    // Entries that cannot be read back are dropped: they read as the
    // initial state anyway.
    final routes = <String, Object?>{
      for (final MapEntry(:key, :value) in _readEqMap().entries)
        if (_eqFromJsonOrNull(value) != null) key: value,
      routeId: {
        'enabled': eq.enabled,
        'preset': eq.presetId,
        'gains': eq.gainsDb,
      },
    };
    return _writeString(SettingsKeys.eqByRoute, jsonEncode(routes));
  }

  @override
  EffectSettings effectsFor(String routeId) {
    _checkRouteId(routeId);
    return _effectsFromJsonOrNull(
          _readJsonMap(SettingsKeys.effectsByRoute)[routeId],
        ) ??
        EffectSettings.initial;
  }

  @override
  Future<void> setEffectsFor(String routeId, EffectSettings effects) {
    _checkRouteId(routeId);
    // Entries that cannot be read back are dropped, as for the equalizer.
    final routes = <String, Object?>{
      for (final MapEntry(:key, :value) in _readJsonMap(
        SettingsKeys.effectsByRoute,
      ).entries)
        if (_effectsFromJsonOrNull(value) != null) key: value,
      routeId: {
        'bassBoost': effects.bassBoost,
        'widerStereo': effects.widerStereo,
      },
    };
    return _writeString(SettingsKeys.effectsByRoute, jsonEncode(routes));
  }

  @override
  int get sleepTimerCustomMinutes {
    final raw = _prefs.get(SettingsKeys.sleepTimerCustomMinutes);
    return raw is int && _sleepMinutesValid(raw)
        ? raw
        : SettingsDefaults.sleepTimerCustomMinutes;
  }

  @override
  Future<void> setSleepTimerCustomMinutes(int minutes) async {
    if (!_sleepMinutesValid(minutes)) {
      throw ArgumentError.value(
        minutes,
        'minutes',
        'Must be a multiple of ${SettingsLimits.sleepTimerStepMinutes} '
            'within ${SettingsLimits.sleepTimerMinMinutes}–'
            '${SettingsLimits.sleepTimerMaxMinutes}',
      );
    }
    return _writeInt(SettingsKeys.sleepTimerCustomMinutes, minutes);
  }

  @override
  bool get sleepTimerFadeOut => _readBool(
    SettingsKeys.sleepTimerFadeOut,
    SettingsDefaults.sleepTimerFadeOut,
  );

  @override
  Future<void> setSleepTimerFadeOut(bool enabled) =>
      _writeBool(SettingsKeys.sleepTimerFadeOut, enabled);

  @override
  Set<String> get includedFolders =>
      _readFolders(SettingsKeys.includedFolders) ??
      SettingsDefaults.includedFolders;

  @override
  Future<void> setIncludedFolders(Set<String> paths) =>
      _writeFolders(SettingsKeys.includedFolders, paths);

  @override
  Set<String> get excludedFolders =>
      _readFolders(SettingsKeys.excludedFolders) ??
      SettingsDefaults.excludedFolders;

  @override
  Future<void> setExcludedFolders(Set<String> paths) =>
      _writeFolders(SettingsKeys.excludedFolders, paths);

  @override
  DateTime? get lastScanAt {
    final raw = _prefs.get(SettingsKeys.lastScanAt);
    if (raw is! String) return SettingsDefaults.lastScanAt;
    return DateTime.tryParse(raw)?.toUtc() ?? SettingsDefaults.lastScanAt;
  }

  @override
  Future<void> setLastScanAt(DateTime at) =>
      _writeString(SettingsKeys.lastScanAt, at.toUtc().toIso8601String());

  @override
  LibraryList libraryListIn(AppMode mode) =>
      _readEnum(SettingsKeys.libraryList(mode), LibraryList.values) ??
      SettingsDefaults.libraryList;

  @override
  Future<void> setLibraryListIn(AppMode mode, LibraryList list) =>
      _writeString(SettingsKeys.libraryList(mode), list.name);

  @override
  Map<LibraryList, LibrarySort> librarySortsIn(AppMode mode) {
    final raw = _prefs.get(SettingsKeys.librarySorts(mode));
    if (raw is! String) return SettingsDefaults.librarySorts;
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return SettingsDefaults.librarySorts;
    }
    if (decoded is! Map<String, Object?>) return SettingsDefaults.librarySorts;
    final lists = LibraryList.values.asNameMap();
    final sorts = LibrarySort.values.asNameMap();
    // Unknown names and orders a list does not offer are left out.
    return Map.unmodifiable({
      for (final MapEntry(:key, :value) in decoded.entries)
        if ((lists[key], value is String ? sorts[value] : null)
            case (final LibraryList list, final LibrarySort sort)
            when list.sorts.contains(sort))
          list: sort,
    });
  }

  @override
  Future<void> setLibrarySortIn(
    AppMode mode,
    LibraryList list,
    LibrarySort sort,
  ) async {
    list.checkSort(sort);
    final sorts = {...librarySortsIn(mode), list: sort};
    return _writeString(
      SettingsKeys.librarySorts(mode),
      jsonEncode({
        for (final MapEntry(:key, :value) in sorts.entries)
          key.name: value.name,
      }),
    );
  }

  @override
  LibraryLayout libraryLayoutIn(AppMode mode) =>
      _readEnum(SettingsKeys.libraryLayout(mode), LibraryLayout.values) ??
      SettingsDefaults.libraryLayout;

  @override
  Future<void> setLibraryLayoutIn(AppMode mode, LibraryLayout layout) =>
      _writeString(SettingsKeys.libraryLayout(mode), layout.name);

  // `get` instead of the typed getters: those throw on a value of another
  // type, and a getter here must fall back to its default instead.
  T? _readEnum<T extends Enum>(String key, List<T> values) {
    final raw = _prefs.get(key);
    return raw is String ? values.asNameMap()[raw] : null;
  }

  bool _readBool(String key, bool fallback) {
    final raw = _prefs.get(key);
    return raw is bool ? raw : fallback;
  }

  static bool _crossfadeInRange(int seconds) =>
      seconds >= SettingsLimits.crossfadeMinSeconds &&
      seconds <= SettingsLimits.crossfadeMaxSeconds;

  static bool _speedInRange(double speed) =>
      speed >= SettingsLimits.minSpeed && speed <= SettingsLimits.maxSpeed;

  static bool _sleepMinutesValid(int minutes) =>
      minutes >= SettingsLimits.sleepTimerMinMinutes &&
      minutes <= SettingsLimits.sleepTimerMaxMinutes &&
      minutes % SettingsLimits.sleepTimerStepMinutes == 0;

  static void _checkRouteId(String routeId) {
    if (routeId.isEmpty) {
      throw ArgumentError.value(routeId, 'routeId', 'Must not be empty');
    }
  }

  Map<String, Object?> _readEqMap() => _readJsonMap(SettingsKeys.eqByRoute);

  /// The JSON object stored under [key]; empty when there is none or it
  /// cannot be read.
  Map<String, Object?> _readJsonMap(String key) {
    final raw = _prefs.get(key);
    if (raw is! String) return const {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, Object?> ? decoded : const {};
    } on FormatException {
      return const {};
    }
  }

  static EffectSettings? _effectsFromJsonOrNull(Object? json) => switch (json) {
    {'bassBoost': final bool bassBoost, 'widerStereo': final bool wide} =>
      EffectSettings(bassBoost: bassBoost, widerStereo: wide),
    _ => null,
  };

  static EqSettings _eqFromJson(Object? json) =>
      _eqFromJsonOrNull(json) ?? EqSettings.initial;

  static EqSettings? _eqFromJsonOrNull(Object? json) {
    if (json
        case {
          'enabled': final bool enabled,
          'preset': final String? preset,
          'gains': final List<Object?> gains,
        }
        when gains.every((gain) => gain is num)) {
      try {
        return EqSettings(
          enabled: enabled,
          presetId: preset,
          gainsDb: [for (final gain in gains) (gain! as num).toDouble()],
        );
      } on ArgumentError {
        return null; // wrong band count, out of range, empty preset id
      }
    }
    return null;
  }

  Set<String>? _readFolders(String key) {
    final raw = _prefs.get(key);
    if (raw is! List || raw.any((path) => path is! String || path.isEmpty)) {
      return null;
    }
    return Set.unmodifiable(raw.cast<String>());
  }

  Future<void> _writeFolders(String key, Set<String> paths) async {
    final normalised = {for (final path in paths) Folder.normalizePath(path)};
    return _check(key, _prefs.setStringList(key, normalised.toList()..sort()));
  }

  Future<void> _writeString(String key, String value) =>
      _check(key, _prefs.setString(key, value));

  Future<void> _writeBool(String key, bool value) =>
      _check(key, _prefs.setBool(key, value));

  Future<void> _writeInt(String key, int value) =>
      _check(key, _prefs.setInt(key, value));

  Future<void> _writeDouble(String key, double value) =>
      _check(key, _prefs.setDouble(key, value));

  // The plugin updates its cache before the platform answers; on a refused
  // write, reload the cache from the device so getters keep telling the truth.
  Future<void> _check(String key, Future<bool> write) async {
    if (await write) return;
    await _prefs.reload();
    throw SettingsWriteException(key);
  }
}
