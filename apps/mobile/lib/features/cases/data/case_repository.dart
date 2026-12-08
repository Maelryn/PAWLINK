import '../../../core/map/geo_bounds.dart';
import 'case_models.dart';

abstract interface class CaseRepository {
  /// Every case, newest first, and again each time one is added or changes,
  /// so a report made elsewhere in the app shows up on the map at once.
  /// API: GET /cases (polling or a socket until the backend pushes)
  ///
  /// [bounds] is the visible map box: the API only returns what is inside it,
  /// and only reads the whole country when the map has not spoken yet.
  Stream<List<Case>> watchCases({GeoBounds? bounds});

  /// Publishes a new case; the Signaler flow calls it.
  /// API: POST /cases — one `probeIds` entry per photo, in the same order.
  Future<Case> addCase(Case newCase, {List<String> probeIds = const []});

  /// The viewer offers to help. An open case becomes in progress; offering
  /// twice changes nothing. Fails on a case that is already resolved.
  /// API: POST /cases/:id/helpers
  Future<Case> offerHelp({required String caseId, required HelpType helpType});
}
