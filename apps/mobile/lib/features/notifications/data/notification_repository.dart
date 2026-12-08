import 'notification_models.dart';

/// The account's notifications, newest first.
abstract interface class NotificationRepository {
  /// API: GET /me/notifications
  Future<List<AppNotification>> notifications();

  /// API: PATCH /me/notifications/:id/read
  Future<void> markRead(String id);

  /// API: POST /me/notifications/read-all
  Future<void> markAllRead();
}

/// Demo stand-in so the screen works offline like the other tabs.
class FakeNotificationRepository implements NotificationRepository {
  FakeNotificationRepository({List<AppNotification>? seed})
    : _items = [...(seed ?? _demo())];

  final List<AppNotification> _items;

  static List<AppNotification> _demo() {
    final now = DateTime.now();
    AppNotification item(
      String id,
      NotificationKind kind,
      String subject,
      String href, {
      required bool read,
      required Duration ago,
    }) => AppNotification(
      id: id,
      kind: kind,
      subject: subject,
      href: href,
      read: read,
      createdAt: now.subtract(ago),
    );

    return [
      item(
        'n1',
        NotificationKind.booking,
        'Yasmine Belkacem',
        '/services/s2',
        read: false,
        ago: const Duration(minutes: 12),
      ),
      item(
        'n2',
        NotificationKind.review,
        'Amine Haddad',
        '/services/s2',
        read: false,
        ago: const Duration(hours: 2),
      ),
      item(
        'n3',
        NotificationKind.help,
        'Chien blessé à Hydra',
        '/carte',
        read: true,
        ago: const Duration(hours: 9),
      ),
      item(
        'n4',
        NotificationKind.adoptAccepted,
        'Loulou',
        '/adopter/a1',
        read: true,
        ago: const Duration(days: 1),
      ),
    ];
  }

  @override
  Future<List<AppNotification>> notifications() async =>
      List.unmodifiable(_items);

  @override
  Future<void> markRead(String id) async {
    final index = _items.indexWhere((n) => n.id == id);
    if (index >= 0) _items[index] = _items[index].markRead();
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].markRead();
    }
  }
}
