import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrefsState {
  const PrefsState({this.localeCode = 'en', this.themeMode = ThemeMode.system});
  final String localeCode;
  final ThemeMode themeMode;

  Locale get locale => Locale(localeCode);
  bool get isPersian => localeCode == 'fa';

  PrefsState copyWith({String? localeCode, ThemeMode? themeMode}) =>
      PrefsState(localeCode: localeCode ?? this.localeCode, themeMode: themeMode ?? this.themeMode);
}

/// Non-secret UI preferences only. Credentials never live here.
class PrefsController extends AsyncNotifier<PrefsState> {
  static const _kLocale = 'personal_os.locale';
  static const _kTheme = 'personal_os.theme_mode';

  @override
  Future<PrefsState> build() async {
    final prefs = await SharedPreferences.getInstance();
    final locale = prefs.getString(_kLocale) ?? 'en';
    final themeIndex = prefs.getInt(_kTheme);
    final mode = themeIndex == null || themeIndex < 0 || themeIndex >= ThemeMode.values.length
        ? ThemeMode.system
        : ThemeMode.values[themeIndex];
    return PrefsState(localeCode: locale == 'fa' ? 'fa' : 'en', themeMode: mode);
  }

  Future<void> setLocale(String code) async {
    final next = (state.value ?? const PrefsState()).copyWith(localeCode: code == 'fa' ? 'fa' : 'en');
    state = AsyncData(next);
    await (await SharedPreferences.getInstance()).setString(_kLocale, next.localeCode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final next = (state.value ?? const PrefsState()).copyWith(themeMode: mode);
    state = AsyncData(next);
    await (await SharedPreferences.getInstance()).setInt(_kTheme, mode.index);
  }
}

final prefsProvider = AsyncNotifierProvider<PrefsController, PrefsState>(PrefsController.new);
