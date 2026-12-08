import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/api/api_config.dart';
import 'package:pawlink/core/theme/app_theme.dart';
import 'package:pawlink/features/auth/presentation/account_screen.dart';

void main() {
  test('the API is off unless a build enables it', () {
    expect(ApiConfig.enabled, isFalse);
    expect(ApiConfig.on(ApiFeature.auth), isFalse);
    expect(ApiConfig.on(ApiFeature.cases), isFalse);
  });

  testWidgets('account screen explains demo mode instead of crashing', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.light(), home: const AccountScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Mon compte'), findsOneWidget);
    expect(find.text('Mode démo'), findsOneWidget);
    // No sign-in form without a server.
    expect(find.text('Se connecter'), findsNothing);
  });
}
