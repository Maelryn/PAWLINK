import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/i18n/app_strings.dart';
import 'package:pawlink/core/i18n/locale_provider.dart';
import 'package:pawlink/features/adopt/data/adoption_models.dart' show Species;
import 'package:pawlink/features/report/data/report_models.dart';
import 'package:pawlink/features/report/presentation/widgets/animal_step.dart';
import 'package:pawlink/core/theme/app_theme.dart';
import 'package:pawlink/features/report/providers.dart';

void main() {
  testWidgets('choosing Other reveals a name field that unlocks Continue', (
    tester,
  ) async {
    // Phone-sized surface: the 12-tile grid + field needs real height
    // (in the app the step scrolls inside _FormView).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: AnimalStep()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No name field until Other is picked.
    expect(find.byKey(const ValueKey('report-other-name')), findsNothing);

    await tester.tap(find.text('Autre'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('report-other-name')), findsOneWidget);
    expect(find.text('Nom de l\'animal'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('report-other-name')),
      'Renard',
    );
    await tester.pumpAndSettle();

    expect(container.read(reportControllerProvider).draft.otherName, 'Renard');
    expect(
      container.read(reportControllerProvider).draft.species,
      Species.other,
    );
  });

  test('Other without a name cannot continue from the animal step', () {
    const unnamed = ReportState(
      step: 2,
      draft: ReportDraft(species: Species.other),
    );
    expect(unnamed.canContinue, isFalse);

    const named = ReportState(
      step: 2,
      draft: ReportDraft(species: Species.other, otherName: 'Renard'),
    );
    expect(named.canContinue, isTrue);

    const dog = ReportState(step: 2, draft: ReportDraft(species: Species.dog));
    expect(dog.canContinue, isTrue);
  });

  test('the custom name becomes the species display name', () {
    final fr = stringsForLocale(AppLocale.fr);
    const draft = ReportDraft(species: Species.other, otherName: '  Renard  ');
    expect(draftSpeciesName(fr, draft), 'Renard');

    const unnamed = ReportDraft(species: Species.other);
    expect(draftSpeciesName(fr, unnamed), 'Autre');

    const dog = ReportDraft(species: Species.dog, otherName: 'ignored');
    expect(draftSpeciesName(fr, dog), 'Chien');
  });
}
