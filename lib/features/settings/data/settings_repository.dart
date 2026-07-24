import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in ProviderScope');
});

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return _loadThemeMode(prefs);
  }

  static ThemeMode _loadThemeMode(SharedPreferences prefs) {
    final isDark = prefs.getBool('isDarkMode');
    if (isDark == null) return ThemeMode.system;
    return isDark ? ThemeMode.dark : ThemeMode.light;
  }

  void setMode(ThemeMode mode) {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    if (mode == ThemeMode.dark) {
      prefs.setBool('isDarkMode', true);
    } else if (mode == ThemeMode.light) {
      prefs.setBool('isDarkMode', false);
    } else {
      prefs.remove('isDarkMode');
    }
  }
}

final unitProvider = NotifierProvider<UnitNotifier, bool>(UnitNotifier.new);

class UnitNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool('isKg') ?? true;
  }

  void toggleUnit() {
    state = !state;
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setBool('isKg', state);
  }
}
