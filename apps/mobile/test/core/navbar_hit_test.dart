import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/features/adopt/presentation/adopt_screen.dart';
import 'package:pawlink/features/home/presentation/home_screen.dart';
import 'package:pawlink/features/notifications/presentation/notifications_screen.dart';
import 'package:pawlink/main.dart';

/// Regression: navbar buttons must answer over their whole cell, not only
/// over the icon/label glyphs. Each tap lands *outside* the glyph box but
/// inside the button's cell/row.
void main() {
  testWidgets('bottom nav tab answers beside its label, not only on it', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: PawLinkApp()));
    await tester.pumpAndSettle();

    final adopt = find.bySemanticsLabel('Adopter');
    final center = tester.getCenter(adopt);
    await tester.tapAt(center + const Offset(34, 0));
    await tester.pumpAndSettle();

    expect(find.byType(AdoptScreen), findsOneWidget);
  });

  testWidgets('create button answers beside the + glyph', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PawLinkApp()));
    await tester.pumpAndSettle();

    final create = find.byKey(const ValueKey('nav-create'));
    await tester.tapAt(tester.getCenter(create) + const Offset(34, 0));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('create-report')), findsOneWidget);
  });

  testWidgets('header bell answers above its circle, within the header row', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: PawLinkApp()));
    await tester.pumpAndSettle();

    // Label carries the unread count ("2 notifications non lues").
    final bell = find.bySemanticsLabel(RegExp('notifications', caseSensitive: false));
    await tester.tapAt(tester.getCenter(bell) + const Offset(0, -24));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsScreen), findsOneWidget);
  });

  testWidgets('brand logo goes home from another tab', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: PawLinkApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Adopter').last);
    await tester.pumpAndSettle();
    expect(find.byType(AdoptScreen), findsOneWidget);

    await tester.tap(find.text('pawlink'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
