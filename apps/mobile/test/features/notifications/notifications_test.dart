import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlink/core/router/app_router.dart';
import 'package:pawlink/core/theme/app_theme.dart';
import 'package:pawlink/features/notifications/data/notification_models.dart';
import 'package:pawlink/features/notifications/data/notification_repository.dart';
import 'package:pawlink/features/notifications/presentation/notifications_screen.dart';
import 'package:pawlink/core/i18n/app_strings.dart';
import 'package:pawlink/core/i18n/locale_provider.dart';

void main() {
  group('AppNotification.fromJson', () {
    test('reads the wire shape', () {
      final notification = AppNotification.fromJson({
        'id': 'n1',
        'userId': 'u3',
        'kind': 'booking',
        'subject': 'Ines Khelifi',
        'href': '/account?tab=pro',
        'read': false,
        'createdAt': '2026-12-08T10:00:00.000Z',
      });

      expect(notification, isNotNull);
      expect(notification!.kind, NotificationKind.booking);
      expect(notification.read, isFalse);
      expect(notification.messageFor(stringsForLocale(AppLocale.fr)), contains('Ines Khelifi'));
      expect(notification.messageFor(stringsForLocale(AppLocale.fr)), contains('rendez-vous'));
    });

    test('an unknown kind falls back instead of breaking the list', () {
      final notification = AppNotification.fromJson({
        'id': 'n2',
        'kind': 'brandNewKind',
        'subject': 'Loulou',
        'href': '',
        'read': true,
        'createdAt': 'not-a-date',
      });

      expect(notification, isNotNull);
      expect(notification!.kind, NotificationKind.help);
      expect(notification.read, isTrue);
      expect(notification.createdAt, isA<DateTime>());
    });

    test('a row without id is skipped', () {
      expect(AppNotification.fromJson({'kind': 'booking'}), isNull);
      expect(AppNotification.fromJson('nope'), isNull);
    });
  });

  group('notificationTarget', () {
    test('translates web hrefs to mobile routes', () {
      expect(notificationTarget('/services/s2').route, '/services/s2');
      expect(notificationTarget('/adopter/a1').route, '/adopter/a1');
      expect(notificationTarget('/cases/c12#verify').caseId, 'c12');
      expect(notificationTarget('/cases/c12#verify').route, '/carte');
      expect(
        notificationTarget('/account?tab=requests').route,
        AppRoutes.settings,
      );
    });
  });

  test('the fake repository marks reads', () async {
    final repository = FakeNotificationRepository();
    final before = await repository.notifications();
    final unread = before.where((n) => !n.read).toList();
    expect(unread, isNotEmpty);

    await repository.markRead(unread.first.id);
    var after = await repository.notifications();
    expect(after.firstWhere((n) => n.id == unread.first.id).read, isTrue);

    await repository.markAllRead();
    after = await repository.notifications();
    expect(after.every((n) => n.read), isTrue);
  });

  testWidgets('the screen lists demo notifications in demo mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const NotificationsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.textContaining('rendez-vous de Yasmine'), findsOneWidget);
    expect(find.text('Tout marquer comme lu'), findsOneWidget);
  });
}
