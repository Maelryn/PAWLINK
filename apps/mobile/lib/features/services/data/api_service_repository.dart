import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/paginated.dart';
import 'service_mapper.dart';
import 'service_models.dart';
import 'service_repository.dart';

/// The live service directory, read from `apps/backend`.
class ApiServiceRepository implements ServiceRepository {
  ApiServiceRepository(this._client);

  final ApiClient _client;

  /// One page is enough for the directory (the API caps it at 100).
  static const int pageSize = 100;

  @override
  Future<List<Service>> services() async {
    final page = Paginated.fromJson(
      await _client.getJson('/services', query: {'pageSize': pageSize}),
      ServiceMapper.service,
    );
    return page.items;
  }

  @override
  Future<Service?> service(String id) async {
    try {
      return ServiceMapper.service(await _client.getJson('/services/$id'));
    } on ApiException catch (error) {
      if (error.status == 404) return null;
      rethrow;
    }
  }

  @override
  Future<List<Review>> reviews(String serviceId) async {
    final page = Paginated.fromJson(
      await _client.getJson(
        '/services/$serviceId/reviews',
        query: {'pageSize': pageSize},
      ),
      ServiceMapper.review,
    );
    return page.items;
  }

  /// The API allows one review per account: a second one is refused with
  /// `REVIEW_EXISTS`, which is reported in French to the screen.
  @override
  Future<Review> saveReview({
    required String serviceId,
    required int rating,
    required String text,
  }) async {
    try {
      final json = await _client.postJson(
        '/services/$serviceId/reviews',
        body: {'rating': rating, 'text': text},
      );
      return ServiceMapper.review(json);
    } on ApiException catch (error) {
      if (error.code == 'REVIEW_EXISTS') {
        throw const ApiException(
          status: 409,
          code: 'REVIEW_EXISTS',
          message: 'Vous avez déjà laissé un avis sur ce lieu.',
        );
      }
      rethrow;
    }
  }

  /// There is no `/services/:id/bookings/mine` route: the API lists the
  /// caller's bookings (`GET /me/bookings`) and this keeps the latest live one.
  @override
  Future<Booking?> myBooking(String serviceId) async {
    final page = Paginated.fromJson(
      await _client.getJson('/me/bookings', query: {'pageSize': pageSize}),
      ServiceMapper.booking,
    );
    final mine = [
      for (final booking in page.items)
        if (booking.serviceId == serviceId &&
            booking.status != BookingStatus.cancelled)
          booking,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return mine.isEmpty ? null : mine.first;
  }

  @override
  Future<Booking> sendBooking({
    required String serviceId,
    required String date,
    required String time,
    required String animal,
    required String reason,
  }) async {
    final json = await _client.postJson(
      '/services/$serviceId/bookings',
      body: {'date': date, 'time': time, 'animal': animal, 'reason': reason},
    );
    return ServiceMapper.booking(json);
  }

  @override
  Future<void> cancelBooking(String bookingId) =>
      _client.delete('/bookings/$bookingId');
}
