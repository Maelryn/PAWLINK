import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/paginated.dart';
import 'adoption_mapper.dart';
import 'adoption_models.dart';
import 'adoption_repository.dart';

/// The live adoption marketplace, read from `apps/backend`.
///
/// `GET /adoptions` is public and defaults to approved listings. The viewer's
/// own pending listing comes back too when a bearer token is present.
class ApiAdoptionRepository implements AdoptionRepository {
  ApiAdoptionRepository(this._client);

  final ApiClient _client;

  /// The API caps a page at 100; the marketplace is small enough for one page.
  static const int pageSize = 100;

  @override
  Future<List<AdoptionProfile>> listings() async {
    final page = Paginated.fromJson(
      await _client.getJson('/adoptions', query: {'pageSize': pageSize}),
      AdoptionMapper.profile,
    );
    return page.items;
  }

  @override
  Future<AdoptionProfile?> listing(String id) async {
    try {
      return AdoptionMapper.profile(await _client.getJson('/adoptions/$id'));
    } on ApiException catch (error) {
      // A listing the caller may not see is a 404 by design.
      if (error.status == 404) return null;
      rethrow;
    }
  }

  /// There is no `/adoptions/:id/requests/mine` route: the API exposes the
  /// requests of the caller (`GET /me/requests`) and this picks the live one.
  @override
  Future<AdoptionRequest?> myRequest(String adoptionId) async {
    final page = Paginated.fromJson(
      await _client.getJson('/me/requests', query: {'pageSize': pageSize}),
      AdoptionMapper.request,
    );
    for (final request in page.items) {
      if (request.adoptionId == adoptionId &&
          request.status != RequestStatus.cancelled) {
        return request;
      }
    }
    return null;
  }

  @override
  Future<AdoptionRequest> sendRequest({
    required String adoptionId,
    required String message,
    required HousingType housing,
    required bool experience,
  }) async {
    final json = await _client.postJson(
      '/adoptions/$adoptionId/requests',
      body: {
        'message': message,
        'housing': housing.name,
        'experience': experience,
      },
    );
    return AdoptionMapper.request(json);
  }

  @override
  Future<void> cancelRequest(String requestId) =>
      _client.delete('/requests/$requestId');

  /// Saved listings, as ids (`GET /me/favorites` returns the profiles).
  @override
  Future<Set<String>> favorites() async {
    final page = Paginated.fromJson(
      await _client.getJson('/me/favorites', query: {'pageSize': pageSize}),
      (json) => json['id'] as String? ?? '',
    );
    return {
      for (final id in page.items)
        if (id.isNotEmpty) id,
    };
  }

  @override
  Future<void> setFavorite(String adoptionId, {required bool saved}) async {
    if (saved) {
      await _client.putJson('/me/favorites/$adoptionId');
    } else {
      await _client.delete('/me/favorites/$adoptionId');
    }
  }
}
