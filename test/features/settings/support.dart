// Test helpers for the settings store: a simulated app restart and a
// `SharedPreferences` whose writes the platform refuses.
import 'package:offbeat_music/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Starts from an empty device store (or from [values]) and loads the
/// settings repository on it.
Future<SharedPreferencesSettingsRepository> freshStore([
  Map<String, Object> values = const {},
]) {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferencesSettingsRepository.load();
}

/// Simulates closing and reopening the app: copies what reached the device
/// store (not the plugin's in-memory cache), starts a new store holding only
/// that, and loads a new repository on a new `SharedPreferences` instance.
Future<SharedPreferencesSettingsRepository> restartApp() async {
  final before = await SharedPreferences.getInstance();
  await before.reload(); // the cache now mirrors the device store
  final onDevice = {for (final key in before.getKeys()) key: before.get(key)!};

  final repository = await freshStore(onDevice);
  final after = await SharedPreferences.getInstance();
  if (identical(before, after)) {
    throw StateError('restartApp did not create a new SharedPreferences');
  }
  return repository;
}

/// A `SharedPreferences` whose platform refuses every write. Like the
/// plugin, it updates its cache before the platform answers; `reload`
/// restores the cache from the device.
class RefusingPreferences implements SharedPreferences {
  RefusingPreferences(Map<String, Object> onDevice)
    : _onDevice = Map.of(onDevice),
      _cache = Map.of(onDevice);

  final Map<String, Object> _onDevice;
  final Map<String, Object> _cache;

  @override
  Object? get(String key) => _cache[key];

  @override
  Future<bool> setString(String key, String value) async {
    _cache[key] = value;
    return false;
  }

  @override
  Future<bool> setBool(String key, bool value) async {
    _cache[key] = value;
    return false;
  }

  @override
  Future<bool> setInt(String key, int value) async {
    _cache[key] = value;
    return false;
  }

  @override
  Future<bool> setDouble(String key, double value) async {
    _cache[key] = value;
    return false;
  }

  @override
  Future<bool> setStringList(String key, List<String> value) async {
    _cache[key] = value;
    return false;
  }

  @override
  Future<void> reload() async => _cache
    ..clear()
    ..addAll(_onDevice);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
