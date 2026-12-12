import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/i18n/locale_provider.dart';
import 'package:pawlink/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('the whole shell renders in English when en is selected', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localeProvider.overrideWith(() => LocaleNotifier(AppLocale.en)),
        ],
        child: const PawLinkApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('You saw it.'), findsOneWidget);
    expect(find.text('ACT NOW'), findsOneWidget);
    expect(find.text('Find your companion'), findsOneWidget);
    expect(find.text('Accueil'), findsNothing);
  });

  testWidgets('the Settings language row switches the app live', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: PawLinkApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Paramètres'));
    await tester.pumpAndSettle();
    expect(find.text('LANGUE'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Paramètres'), findsNothing);
  });
}
