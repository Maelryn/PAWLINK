import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pawlink/core/map/user_location.dart';
import 'package:pawlink/features/map/presentation/widgets/case_preview_card.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawlink/features/report/providers.dart';
import 'package:pawlink/main.dart';
import 'package:pawlink/shared/widgets/primary_button.dart';

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Each locate() call consumes the next result (the last one repeats).
Widget _app(List<LocationResult> results) {
  var call = 0;
  return ProviderScope(
    overrides: [
      devicePositionProvider.overrideWithValue(() async {
        final result = results[call < results.length ? call : results.length - 1];
        call++;
        return result;
      }),
    ],
    child: const PawLinkApp(),
  );
}

LocationFound _found(double lat, double lng, {double accuracy = 20, bool isMocked = false}) =>
    LocationFound(
      LatLng(lat, lng),
      accuracyMeters: accuracy,
      isMocked: isMocked,
    );

Future<void> _toLocationStep(WidgetTester tester, List<LocationResult> results) async {
  await tester.pumpWidget(_app(results));
  await tester.pumpAndSettle();
  await tapKey(tester, 'nav-create');
  await tapKey(tester, 'create-report');
  await tapKey(tester, 'report-continue');
}

void main() {
  testWidgets(
    'report flow: demo position, quick questions, then the new case on the map',
    (tester) async {
      await tester.pumpWidget(_app(const [LocationFailed(LocationFailure.denied)]));
      await tester.pumpAndSettle();

      await tapKey(tester, 'nav-create');
      await tapKey(tester, 'create-report');
      expect(find.text('Ajoutez une photo'), findsOneWidget);

      // Photo is optional.
      expect(find.text('Continuer sans photo'), findsOneWidget);
      await tapKey(tester, 'report-continue');

      // No location in tests: the demo position is offered, and marked.
      expect(find.text('Où se trouve l\'animal ?'), findsOneWidget);
      await tapKey(tester, 'report-demo-position');
      expect(find.text('Position de démo'), findsOneWidget);
      await tapKey(tester, 'report-continue');

      // The step stays locked until a species is picked.
      PrimaryButton continueButton() => tester.widget<PrimaryButton>(
        find.byKey(const ValueKey('report-continue')),
      );
      expect(continueButton().onPressed, isNull);
      await tapKey(tester, 'report-species-dog');
      expect(continueButton().onPressed, isNotNull);
      await tapKey(tester, 'report-continue');

      await tapKey(tester, 'report-tag-injured');
      await tapKey(tester, 'report-continue');

      // "Blessé" makes the triage ask two questions.
      expect(find.textContaining('QUESTION 1 SUR 2'), findsOneWidget);
      await tapKey(tester, 'report-answer-no');
      expect(find.textContaining('QUESTION 2 SUR 2'), findsOneWidget);
      await tapKey(tester, 'report-answer-unsure');

      // "Not conscious" forces urgent; the vet advice is there.
      expect(find.text('Urgent'), findsOneWidget);
      expect(
        find.text('Contactez un vétérinaire dès que possible.'),
        findsOneWidget,
      );

      await tapKey(tester, 'report-view-on-map');
      expect(find.byType(CasePreviewCard), findsOneWidget);
      expect(find.textContaining('Chien — Blessé'), findsWidgets);
    },
  );

  testWidgets(
    'a position outside Algeria is refused, the demo one is offered',
    (tester) async {
      await tester.pumpWidget(_app([_found(48.8566, 2.3522)]));
      await tester.pumpAndSettle();

      await tapKey(tester, 'nav-create');
      await tapKey(tester, 'create-report');
      await tapKey(tester, 'report-continue');

      expect(
        find.text('PawLink est disponible uniquement en Algérie'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('report-demo-position')),
        findsOneWidget,
      );
      final next = tester.widget<PrimaryButton>(
        find.byKey(const ValueKey('report-continue')),
      );
      expect(next.onPressed, isNull);
    },
  );

  testWidgets('a real position inside Algeria is used as is', (tester) async {
    await tester.pumpWidget(_app([_found(36.7538, 3.0588)]));
    await tester.pumpAndSettle();

    await tapKey(tester, 'nav-create');
    await tapKey(tester, 'create-report');
    await tapKey(tester, 'report-continue');

    expect(find.text('Position trouvée'), findsOneWidget);
    expect(find.text('Position de démo'), findsNothing);
    final next = tester.widget<PrimaryButton>(
      find.byKey(const ValueKey('report-continue')),
    );
    expect(next.onPressed, isNotNull);
  });

  testWidgets('GPS switched off says so and offers the location settings', (tester) async {
    await _toLocationStep(tester, const [LocationFailed(LocationFailure.serviceDisabled)]);

    expect(find.text('Localisation désactivée'), findsOneWidget);
    expect(find.byKey(const ValueKey('report-open-location-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('report-demo-position')), findsOneWidget);
    final next = tester.widget<PrimaryButton>(
      find.byKey(const ValueKey('report-continue')),
    );
    expect(next.onPressed, isNull);
  });

  testWidgets('permanently refused location offers the app settings', (tester) async {
    await _toLocationStep(tester, const [LocationFailed(LocationFailure.deniedForever)]);

    expect(find.text('Accès à la localisation bloqué'), findsOneWidget);
    expect(find.byKey(const ValueKey('report-open-app-settings')), findsOneWidget);
  });

  testWidgets('no fix at all is unavailable, not denied', (tester) async {
    await _toLocationStep(tester, const [LocationFailed(LocationFailure.unavailable)]);

    expect(find.text('Position introuvable'), findsOneWidget);
    expect(find.byKey(const ValueKey('report-open-app-settings')), findsNothing);
    expect(find.byKey(const ValueKey('report-retry-location')), findsOneWidget);
  });

  testWidgets('after choosing demo, refresh can still switch to the real position', (tester) async {
    await _toLocationStep(tester, [
      const LocationFailed(LocationFailure.denied),
      _found(36.7538, 3.0588),
    ]);

    await tapKey(tester, 'report-demo-position');
    expect(find.text('Position de démo'), findsOneWidget);

    await tapKey(tester, 'report-refresh-location');
    expect(find.text('Position trouvée'), findsOneWidget);
    expect(find.text('précision ±20 m'), findsOneWidget);
  });

  testWidgets('a mocked position is marked, not presented as found on site', (tester) async {
    await _toLocationStep(tester, [_found(36.7538, 3.0588, isMocked: true)]);

    expect(find.text('Position simulée'), findsOneWidget);
    expect(find.text('Position trouvée'), findsNothing);
  });
}
