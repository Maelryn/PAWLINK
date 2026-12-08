import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preference key for the appearance choice (Paramètres).
const String themeModePreferenceKey = 'theme_mode';

/// Light / dark / system, switched from Paramètres and kept across launches.
///
/// `main()` reads the stored value before the first frame and hands it to the
/// notifier through an override, so the chosen theme applies immediately
/// instead of flashing the system theme first.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  ThemeModeNotifier([this._initial]);

  final ThemeMode? _initial;

  @override
  ThemeMode build() => _initial ?? ThemeMode.system;

  void select(ThemeMode mode) {
    state = mode;
    unawaited(_persist(mode));
  }

  Future<void> _persist(ThemeMode mode) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(themeModePreferenceKey, mode.name);
    } catch (_) {
      // No plugin (tests, desktop shells): the choice still applies live.
    }
  }

  /// The stored choice, or null when nothing was ever picked.
  static ThemeMode? fromName(String? name) => switch (name) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => null,
  };
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Reads the saved appearance before the app starts.
Future<ThemeMode?> restoreThemeMode() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    return ThemeModeNotifier.fromName(
      preferences.getString(themeModePreferenceKey),
    );
  } catch (_) {
    return null;
  }
}
