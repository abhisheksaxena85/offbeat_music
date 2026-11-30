import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_mode.g.dart';

/// Which theme the app shows: system, dark or light. Dark is the default
/// (`design-direction.md` §2.1).
///
/// Held in memory for now; the settings store (WI-021) and Appearance
/// (WI-039) persist and change it.
@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  @override
  ThemeMode build() => ThemeMode.dark;

  /// Switches the app to [mode].
  void set(ThemeMode mode) => state = mode;
}
