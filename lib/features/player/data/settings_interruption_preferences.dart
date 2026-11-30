import '../../settings/domain/settings_repository.dart';
import '../domain/audio_focus.dart';

/// [InterruptionPreferences] read from the settings store (S-51), so a
/// change in Settings applies to the next interruption.
final class SettingsInterruptionPreferences implements InterruptionPreferences {
  const SettingsInterruptionPreferences(this._settings);

  final SettingsRepository _settings;

  @override
  bool get resumeAfterCall => _settings.resumeAfterCall;

  @override
  bool get pauseOnHeadphonesDisconnect => _settings.pauseOnHeadphonesDisconnect;
}
