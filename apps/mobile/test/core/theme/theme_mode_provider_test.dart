import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/theme/theme_mode_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fromName reads what select wrote, and tolerates junk', () {
    expect(ThemeModeNotifier.fromName('light'), ThemeMode.light);
    expect(ThemeModeNotifier.fromName('dark'), ThemeMode.dark);
    expect(ThemeModeNotifier.fromName('system'), ThemeMode.system);
    expect(ThemeModeNotifier.fromName(null), isNull);
    expect(ThemeModeNotifier.fromName('sepia'), isNull);
  });

  test('select persists the choice for the next launch', () async {
    SharedPreferences.setMockInitialValues({});

    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(themeModeProvider.notifier).select(ThemeMode.dark);
    expect(container.read(themeModeProvider), ThemeMode.dark);

    // The write is asynchronous: let it land.
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final preferences = await SharedPreferences.getInstance();
      if (preferences.getString(themeModePreferenceKey) == 'dark') break;
    }

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(themeModePreferenceKey), 'dark');
    expect(await restoreThemeMode(), ThemeMode.dark);
  });

  test('an initial value (from main) wins over the system default', () {
    final container = ProviderContainer(
      overrides: [
        themeModeProvider.overrideWith(() => ThemeModeNotifier(ThemeMode.dark)),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  test('restoreThemeMode is null when nothing was saved', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await restoreThemeMode(), isNull);
  });
}
