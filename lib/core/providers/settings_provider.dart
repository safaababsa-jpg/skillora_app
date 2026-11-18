import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// يتم تزويده في main.dart
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('override in main()'),
);

class SettingsState {
  final ThemeMode themeMode;
  final Locale locale;

  const SettingsState({required this.themeMode, required this.locale});

  SettingsState copyWith({ThemeMode? themeMode, Locale? locale}) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        locale: locale ?? this.locale,
      );
}

class SettingsNotifier extends Notifier<SettingsState> {
  late final SharedPreferences _prefs;

  @override
  SettingsState build() {
    _prefs = ref.read(sharedPrefsProvider);

    final themeName = _prefs.getString('theme') ?? 'light';
    final lang = _prefs.getString('lang') ?? 'ar';

    return SettingsState(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => ThemeMode.light,
      ),
      locale: Locale(lang),
    );
  }

  void setThemeMode(ThemeMode mode) {
    _prefs.setString('theme', mode.name);
    state = state.copyWith(themeMode: mode);
  }

  void setLocale(Locale locale) {
    _prefs.setString('lang', locale.languageCode);
    state = state.copyWith(locale: locale);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);