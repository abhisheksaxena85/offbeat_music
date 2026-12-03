import 'package:flutter/material.dart' show ThemeMode;

import '../../library/domain/library_sort.dart';
import 'effect_settings.dart';
import 'eq_settings.dart';
import 'fixed_accent.dart';
import 'settings_values.dart';

/// The person's settings, read synchronously and written asynchronously.
///
/// Getters never throw: a value that was never written, or one that cannot
/// be read back (wrong type, unknown name, out of range), returns its
/// default from [SettingsDefaults]. Setters complete once the value is
/// stored and throw [SettingsWriteException] when the platform refuses to
/// store it; a value out of range throws [ArgumentError] before anything is
/// written.
///
/// Sound settings are one value for both modes: a setting made in Studio
/// keeps applying in Simple (`mode-question.md`, "What happens on a switch").
abstract interface class SettingsRepository {
  /// The chosen mode, or `null` while "Simple or Studio?" is unanswered:
  /// nothing is pre-selected (`mode-question.md` §2).
  AppMode? get appMode;
  Future<void> setAppMode(AppMode mode);

  /// Whether first run (Launch → Welcome → mode → Music access) is finished.
  /// Until it is, the app opens first run again (`mode-question.md` §3).
  bool get firstRunComplete;
  Future<void> setFirstRunComplete(bool complete);

  // Appearance ---------------------------------------------------------------

  /// Theme: system, dark or light (S-60 in Simple, S-61 in Studio).
  ThemeMode get themeMode;
  Future<void> setThemeMode(ThemeMode mode);

  /// Accent colour source (S-61).
  AccentSource get accentSource;
  Future<void> setAccentSource(AccentSource source);

  /// The swatch used when [accentSource] is [AccentSource.fixed] (S-61).
  /// Kept while the source is the artwork, so switching back restores it.
  FixedAccent get fixedAccent;
  Future<void> setFixedAccent(FixedAccent accent);

  /// "True black background" (S-61): `bg` `#000000` in the dark theme
  /// (`design-direction.md` §2.1).
  bool get trueBlack;
  Future<void> setTrueBlack(bool enabled);

  /// "Reduce motion" (S-61): stops the turning sleeve and shape changes.
  bool get reduceMotion;
  Future<void> setReduceMotion(bool enabled);

  /// "Sleeve corners" (S-61).
  SleeveCorners get sleeveCorners;
  Future<void> setSleeveCorners(SleeveCorners corners);

  // Playback (S-51; three of them as switches on Simple's S-60) ---------------

  /// "Crossfade between songs" (S-60 Simple switch; the Studio slider's
  /// "Off" end on S-51).
  bool get crossfadeEnabled;
  Future<void> setCrossfadeEnabled(bool enabled);

  /// Crossfade length in whole seconds, [SettingsLimits.crossfadeMinSeconds]
  /// to [SettingsLimits.crossfadeMaxSeconds] (S-51 slider). Kept while
  /// crossfade is off, so turning it on again restores the length.
  int get crossfadeSeconds;
  Future<void> setCrossfadeSeconds(int seconds);

  /// "Gapless playback".
  bool get gapless;
  Future<void> setGapless(bool enabled);

  /// "Normalise volume": keeps every song at a similar loudness.
  bool get normaliseVolume;
  Future<void> setNormaliseVolume(bool enabled);

  /// Playback speed, 1.0 = "Normal" (S-51), within
  /// [SettingsLimits.minSpeed]…[SettingsLimits.maxSpeed] (WI-042).
  double get playbackSpeed;
  Future<void> setPlaybackSpeed(double speed);

  /// "Resume after a call" (S-51, "When something interrupts").
  bool get resumeAfterCall;
  Future<void> setResumeAfterCall(bool enabled);

  /// "Pause when headphones disconnect" (S-51).
  bool get pauseOnHeadphonesDisconnect;
  Future<void> setPauseOnHeadphonesDisconnect(bool enabled);

  // Equalizer (S-50) ---------------------------------------------------------

  /// Equalizer state for the output route [routeId] ("Saved for …"); a route
  /// never set has [EqSettings.initial]. Throws [ArgumentError] when
  /// [routeId] is empty.
  EqSettings eqFor(String routeId);
  Future<void> setEqFor(String routeId, EqSettings eq);

  /// "Bass boost" and "Wider stereo" for the output route [routeId]
  /// (WI-058), kept with its equalizer; a route never set has
  /// [EffectSettings.initial]. Throws [ArgumentError] when [routeId] is
  /// empty.
  EffectSettings effectsFor(String routeId);
  Future<void> setEffectsFor(String routeId, EffectSettings effects);

  // Sleep timer (S-36, Studio) -----------------------------------------------

  /// "Custom" length in minutes, a multiple of
  /// [SettingsLimits.sleepTimerStepMinutes] within
  /// [SettingsLimits.sleepTimerMinMinutes]…[SettingsLimits.sleepTimerMaxMinutes].
  int get sleepTimerCustomMinutes;
  Future<void> setSleepTimerCustomMinutes(int minutes);

  /// "Fade out": lowers the volume over the last 30 seconds.
  bool get sleepTimerFadeOut;
  Future<void> setSleepTimerFadeOut(bool enabled);

  // Library folders (S-60 "Music folders", S-24) ------------------------------

  /// Folders whose music the library shows, as `Folder.path` values
  /// (normalised with `Folder.normalizePath`, subfolders included). Empty
  /// means every folder on the phone.
  Set<String> get includedFolders;
  Future<void> setIncludedFolders(Set<String> paths);

  /// Folders left out of the library, subfolders included. A folder in both
  /// sets is left out.
  Set<String> get excludedFolders;
  Future<void> setExcludedFolders(Set<String> paths);

  // Library scan (S-60 "Scan for new music", WI-039) ----------------------

  /// When the last scan that could read the music finished (UTC), or null
  /// before the first one. Shown beside "Scan for new music"; not a choice
  /// the person makes, but kept with the settings so it survives a
  /// relaunch.
  DateTime? get lastScanAt;
  Future<void> setLastScanAt(DateTime at);

  // Library choices (S-13; WI-033, stored since WI-040) ----------------------

  /// The list [mode]'s Library shows (its selected type chip). Each mode
  /// keeps its own.
  LibraryList libraryListIn(AppMode mode);
  Future<void> setLibraryListIn(AppMode mode, LibraryList list);

  /// The order picked for each list of [mode]'s Library; a list not in the
  /// map is in its [LibraryList.defaultSort]. A stored order the list does
  /// not offer reads as not picked.
  Map<LibraryList, LibrarySort> librarySortsIn(AppMode mode);

  /// Throws [ArgumentError], storing nothing, when [list] does not offer
  /// [sort] ([LibraryList.sorts]).
  Future<void> setLibrarySortIn(
    AppMode mode,
    LibraryList list,
    LibrarySort sort,
  );

  /// List or grid in [mode]'s Library.
  LibraryLayout libraryLayoutIn(AppMode mode);
  Future<void> setLibraryLayoutIn(AppMode mode, LibraryLayout layout);
}

/// Values a setting has until the person changes it, as drawn on the
/// artboards (`A-S60-Settings`, `B-S60-Settings`, `B-S61-Appearance`,
/// `B-S51-PlaybackSettings`, `B-S50-Equalizer`, `B-S36-SleepTimer`) and as
/// decided by the owner where they disagree (WI-021 execution log).
abstract final class SettingsDefaults {
  static const AppMode? appMode = null;
  static const bool firstRunComplete = false;
  static const ThemeMode themeMode = ThemeMode.dark;
  static const AccentSource accentSource = AccentSource.artwork;
  static const FixedAccent fixedAccent = FixedAccent.brass;
  static const bool trueBlack = false;
  static const bool reduceMotion = false;
  static const SleeveCorners sleeveCorners = SleeveCorners.soft;

  /// Off: ADR-006 ("Off by default; gapless stays exact when off"),
  /// WI-043.
  static const bool crossfadeEnabled = false;
  static const int crossfadeSeconds = 6;
  static const bool gapless = true;

  /// Off as on `A-S60-Settings` (S-51 draws it on): owner decision
  /// 2026-11-30.
  static const bool normaliseVolume = false;
  static const double playbackSpeed = 1.0;
  static const bool resumeAfterCall = true;
  static const bool pauseOnHeadphonesDisconnect = true;

  static const int sleepTimerCustomMinutes = 25;
  static const bool sleepTimerFadeOut = true;

  static const Set<String> includedFolders = {};
  static const Set<String> excludedFolders = {};

  static const DateTime? lastScanAt = null;

  /// The Library opens on Playlists, each list in its default order, as a
  /// list (WI-033).
  static const LibraryList libraryList = LibraryList.playlists;
  static const Map<LibraryList, LibrarySort> librarySorts = {};
  static const LibraryLayout libraryLayout = LibraryLayout.list;
}

/// Ranges of the settings that take a number.
abstract final class SettingsLimits {
  /// The S-51 slider runs from "Off" to "12 s"; on is 1–12 s (WI-043).
  static const int crossfadeMinSeconds = 1;
  static const int crossfadeMaxSeconds = 12;

  /// WI-042: speed 0.5–2.0 (S-51 draws 0.75×, Normal, 1.25×, 1.5×).
  static const double minSpeed = 0.5;
  static const double maxSpeed = 2.0;

  /// S-36 "Custom": − / + change the length by five minutes. The longest
  /// custom length (4 hours, twice the longest preset) is not drawn; WI-038
  /// may change it.
  static const int sleepTimerStepMinutes = 5;
  static const int sleepTimerMinMinutes = 5;
  static const int sleepTimerMaxMinutes = 240;
}

/// The platform did not store a setting.
final class SettingsWriteException implements Exception {
  const SettingsWriteException(this.key);

  /// Storage key of the setting that was not written.
  final String key;

  @override
  String toString() => 'SettingsWriteException: could not store "$key"';
}
