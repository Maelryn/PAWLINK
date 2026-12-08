import '../../../core/api/api_client.dart';
import '../../../core/api/paginated.dart';
import 'notification_models.dart';
import 'notification_repository.dart';

/// The signed-in account's notifications, read from `apps/backend`.
class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._client);

  final ApiClient _client;

  /// One page is enough for the bell screen (the API caps it at 100).
  static const int pageSize = 100;

  @override
  Future<List<AppNotification>> notifications() async {
    final page = Paginated<AppNotification?>.fromJson(
      await _client.getJson('/me/notifications', query: {'pageSize': pageSize}),
      AppNotification.fromJson,
    );
    return [
      for (final item in page.items)
        if (item != null) item,
    ];
  }

  @override
  Future<void> markRead(String id) =>
      _client.patchVoid('/me/notifications/$id/read');

  @override
  Future<void> markAllRead() => _client.postVoid('/me/notifications/read-all');
}
