import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/api/api_config.dart';
import 'package:pawlink/core/theme/app_theme.dart';
import 'package:pawlink/core/theme/theme_mode_provider.dart';
import 'package:pawlink/features/settings/presentation/settings_screen.dart';

void main() {
  test('the API is off unless a build enables it', () {
    expect(ApiConfig.enabled, isFalse);
    expect(ApiConfig.on(ApiFeature.auth), isFalse);
    expect(ApiConfig.on(ApiFeature.cases), isFalse);
  });

  testWidgets('settings explains demo mode instead of showing dead buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('Vous n\'êtes pas connecté'), findsOneWidget);
    expect(find.textContaining('nécessite le serveur'), findsOneWidget);
    // No sign-in action without a server to sign in to.
    expect(find.text('Se connecter'), findsNothing);
    expect(find.text('APPARENCE'), findsOneWidget);
    expect(find.text('Version'), findsOneWidget);
  });

  testWidgets('the theme choice switches the app mode', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Sombre'));
    await tester.pump();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(container.read(themeModeProvider), ThemeMode.dark);
  });
}
