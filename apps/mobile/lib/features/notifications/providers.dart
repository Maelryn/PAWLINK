import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_config.dart';
import '../../core/api/api_providers.dart';
import '../auth/providers.dart';
import 'data/api_notification_repository.dart';
import 'data/notification_models.dart';
import 'data/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (ApiConfig.on(ApiFeature.notifications)) {
    return ApiNotificationRepository(ref.watch(apiClientProvider));
  }
  return FakeNotificationRepository();
});

/// The account's notifications, newest first. Keyed on the signed-in user:
/// switching accounts must not keep showing the previous one's bell.
final notificationsProvider = FutureProvider<List<AppNotification>>((ref) {
  ref.watch(authControllerProvider.select((state) => state.user?.id));
  return ref.watch(notificationRepositoryProvider).notifications();
});

/// Unread count for the header bell; null while unknown or signed out.
final unreadNotificationsProvider = Provider<int?>(
  (ref) => ref
      .watch(notificationsProvider)
      .maybeWhen(
        data: (items) => items.where((n) => !n.read).length,
        orElse: () => null,
      ),
);

class NotificationActions {
  NotificationActions(this._ref);

  final Ref _ref;

  NotificationRepository get _repo => _ref.read(notificationRepositoryProvider);

  /// Opening the screen marks what was tapped as read (optimistically).
  /// A failed call must not block navigation: the row is marked server-side
  /// whenever the request landed, and the next fetch tells the truth.
  Future<void> markRead(AppNotification notification) async {
    if (notification.read) return;
    _ref.invalidate(notificationsProvider);
    try {
      await _repo.markRead(notification.id);
    } catch (_) {
      // Offline or refused: navigation continues in the tile.
    }
    _ref.invalidate(notificationsProvider);
  }

  Future<void> markAllRead() async {
    await _repo.markAllRead();
    _ref.invalidate(notificationsProvider);
  }
}

final notificationActionsProvider = Provider<NotificationActions>(
  NotificationActions.new,
);
