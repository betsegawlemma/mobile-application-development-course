import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/settings.dart';

part 'settings_repository.g.dart';

abstract interface class SettingsRepository {
  Future<Settings> load();
  Future<void> save(Settings settings);
}

/// Stores each field under its own key. shared_preferences keeps values
/// in the platform's preference store (SharedPreferences on Android,
/// NSUserDefaults on iOS); reads are cached in memory after the first load.
class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'settings.themeMode';
  static const _pastEventsKey = 'settings.showPastEvents';

  // TODO(lab): Task 2 — load and save both fields. The theme is stored
  // under _themeKey as the AppThemeMode's name; a missing or unknown
  // name gives AppThemeMode.system. showPastEvents is stored under
  // _pastEventsKey and is true when nothing is stored.
  // test/features/settings/settings_test.dart is the specification.
  @override
  Future<Settings> load() async {
    // Placeholder that uses the keys so the analyser is quiet; replace it.
    _prefs.getKeys().where((k) => k == _themeKey || k == _pastEventsKey);
    return const Settings();
  }

  @override
  Future<void> save(Settings settings) async {}
}

@riverpod
Future<SettingsRepository> settingsRepository(Ref ref) async {
  final prefs = await SharedPreferences.getInstance();
  return SharedPrefsSettingsRepository(prefs);
}
