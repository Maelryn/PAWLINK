import 'dart:async';

import 'package:flutter/material.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Languages the app ships. French is the default (and fullest) locale;
/// English mirrors it key for key (see app_strings.dart).
enum AppLocale {
  fr,
  en;

  String get code => name;

  Locale get toLocale => Locale(code);

  static AppLocale? fromCode(String? code) => switch (code) {
    'fr' => AppLocale.fr,
    'en' => AppLocale.en,
    _ => null,
  };
}

/// Preference key for the language choice (Paramètres).
const String localePreferenceKey = 'locale';

/// French / English, switched from Paramètres and kept across launches.
///
/// Same contract as ThemeModeNotifier: `main()` reads the stored value
/// before the first frame and hands it through an override, so the app
/// opens directly in the chosen language. With nothing saved the app
/// stays French (the historical default; device-language detection can
/// be layered on later without touching call sites).
class LocaleNotifier extends Notifier<AppLocale> {
  LocaleNotifier([this._initial]);

  final AppLocale? _initial;

  @override
  AppLocale build() => _initial ?? AppLocale.fr;

  void select(AppLocale locale) {
    state = locale;
    unawaited(_persist(locale));
  }

  Future<void> _persist(AppLocale locale) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(localePreferenceKey, locale.code);
    } catch (_) {
      // No plugin (tests, desktop shells): the choice still applies live.
    }
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, AppLocale>(
  LocaleNotifier.new,
);

/// Reads the saved language before the app starts.
Future<AppLocale?> restoreLocale() async {
  try {
    final preferences = await SharedPreferences.getInstance();
    return AppLocale.fromCode(preferences.getString(localePreferenceKey));
  } catch (_) {
    return null;
  }
}
