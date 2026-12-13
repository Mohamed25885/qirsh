import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeKey = 'themeMode';
const _remindersKey = 'remindersEnabled';

/// The theme the user chose: System (the default), Dark or Light. A Device
/// preference kept on this phone next to the language (ADR 0011); the app
/// follows it at once.
final themeModeProvider = AsyncNotifierProvider<ThemeModePreference, ThemeMode>(
  ThemeModePreference.new,
);

class ThemeModePreference extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final saved = (await SharedPreferences.getInstance()).getString(_themeKey);
    return ThemeMode.values.where((m) => m.name == saved).firstOrNull ??
        ThemeMode.system;
  }

  Future<void> set(ThemeMode mode) async {
    await (await SharedPreferences.getInstance()).setString(
      _themeKey,
      mode.name,
    );
    state = AsyncData(mode);
  }
}

/// Whether Reminders are on (the default). A Device preference (ADR 0011);
/// while off, nothing is scheduled (ADR 0024).
final remindersEnabledProvider = AsyncNotifierProvider<RemindersEnabled, bool>(
  RemindersEnabled.new,
);

class RemindersEnabled extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async =>
      (await SharedPreferences.getInstance()).getBool(_remindersKey) ?? true;

  Future<void> set(bool on) async {
    await (await SharedPreferences.getInstance()).setBool(_remindersKey, on);
    state = AsyncData(on);
  }
}
